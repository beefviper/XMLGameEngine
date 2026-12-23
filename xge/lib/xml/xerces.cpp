// xerces.cpp
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#include "xml/xerces.h"

#include "engine/folder.h"
#include "engine/package.h"

#include <xercesc/dom/DOMException.hpp>
#include <xercesc/framework/LocalFileInputSource.hpp>
#include <xercesc/framework/MemBufInputSource.hpp>
#include <xercesc/internal/XMLScanner.hpp>
#include <xercesc/sax/Locator.hpp>
#include <xercesc/sax/SAXException.hpp>
#include <xercesc/util/PlatformUtils.hpp>
#include <xercesc/util/XMLException.hpp>
#include <xercesc/util/XMLResourceIdentifier.hpp>
#include <xercesc/util/XMLString.hpp>

#include <filesystem>
#include <iostream>
#include <optional>

namespace xge
{
	namespace
	{
		std::string xmlChToStr(const XMLCh* toTranscode)
		{
			char* transcodeChar = xc::XMLString::transcode(toTranscode);
			std::string transcodeStr = transcodeChar;
			xc::XMLString::release(&transcodeChar);
			return transcodeStr;
		}

		// Text as Xerces's XMLCh, released when it goes.
		class StrToXMLCh
		{
		public:
			explicit StrToXMLCh(const std::string& toTranscode)
			{
				data = xc::XMLString::transcode(toTranscode.c_str());
			}

			~StrToXMLCh()
			{
				try
				{
					xc::XMLString::release(&data);
				}
				catch (...)
				{
				}
			}

			StrToXMLCh(const StrToXMLCh&) = delete;
			StrToXMLCh& operator=(const StrToXMLCh&) = delete;
			StrToXMLCh(StrToXMLCh&& other) = delete;
			StrToXMLCh& operator=(StrToXMLCh&& other) = delete;

			XMLCh* value() const noexcept { return data; }

		private:
			XMLCh* data;
		};

		const std::string nothing;

		// Bytes held elsewhere, for as long as Xerces reads them.
		xc::InputSource* fromMemory(const std::string& bytes, const std::string& name)
		{
			return new xc::MemBufInputSource(reinterpret_cast<const XMLByte*>(bytes.data()), bytes.size(), name.c_str());
		}
	}

	XercesXmlNode::XercesXmlNode(const xc::DOMElement* domElement, const XercesLines* parsedLines) noexcept :
		element(domElement),
		lines(parsedLines)
	{
	}

	int XercesXmlNode::line() const
	{
		if (!element || !lines) { return 0; }
		const auto found = lines->find(element);
		return found == lines->end() ? 0 : found->second;
	}

	void XercesLineParser::startElement(const xc::XMLElementDecl& elemDecl, const unsigned int urlId, const XMLCh* const elemPrefix,
		const xc::RefVectorOf<xc::XMLAttr>& attrList, const XMLSize_t attrCount, const bool isEmpty, const bool isRoot)
	{
		xc::XercesDOMParser::startElement(elemDecl, urlId, elemPrefix, attrList, attrCount, isEmpty, isRoot);

		// The element just made is the current node, an empty one too.
		const xc::Locator* locator = getScanner() ? getScanner()->getLocator() : nullptr;
		if (locator && getCurrentNode())
		{
			lines[getCurrentNode()] = static_cast<int>(locator->getLineNumber());
		}
	}

	std::string XercesXmlNode::getName() const
	{
		return element ? xmlChToStr(element->getTagName()) : std::string{};
	}

	std::string XercesXmlNode::getAttribute(const std::string& name) const
	{
		if (!element) { return {}; }

		StrToXMLCh attr(name);
		return xmlChToStr(element->getAttribute(attr.value()));
	}

	std::vector<std::pair<std::string, std::string>> XercesXmlNode::getAttributes() const
	{
		std::vector<std::pair<std::string, std::string>> attributes;
		if (!element) { return attributes; }
		const xc::DOMNamedNodeMap* map = element->getAttributes();
		for (XMLSize_t i = 0; map != nullptr && i < map->getLength(); ++i)
		{
			const xc::DOMNode* attribute = map->item(i);
			attributes.emplace_back(xmlChToStr(attribute->getNodeName()), xmlChToStr(attribute->getNodeValue()));
		}
		return attributes;
	}

	std::string XercesXmlNode::getText() const
	{
		std::string text;
		if (!element) { return text; }

		for (const xc::DOMNode* child = element->getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			if (child->getNodeType() == xc::DOMNode::TEXT_NODE || child->getNodeType() == xc::DOMNode::CDATA_SECTION_NODE)
			{
				text += xmlChToStr(child->getNodeValue());
			}
		}

		return text;
	}

	std::unique_ptr<XmlNode> XercesXmlNode::getFirstChild() const
	{
		if (!element) { return nullptr; }
		const auto* child = element->getFirstElementChild();
		return child ? std::make_unique<XercesXmlNode>(child, lines) : nullptr;
	}

	std::unique_ptr<XmlNode> XercesXmlNode::getNextSibling() const
	{
		if (!element) { return nullptr; }
		const auto* sibling = element->getNextElementSibling();
		return sibling ? std::make_unique<XercesXmlNode>(sibling, lines) : nullptr;
	}

	void XercesXmlDocument::ParserErrorHandler::reportParseException(const xc::SAXParseException& ex, bool isError)
	{
		const std::string where = "line " + std::to_string(ex.getLineNumber()) + " column " + std::to_string(ex.getColumnNumber());
		const std::string message = xmlChToStr(ex.getMessage());
		if (!isError) { std::cerr << "warning: " << where << ": " << message << '\n'; }

		// Kept, so the error a front end shows says what was wrong and where,
		// not only that something was.
		if (isError && first.empty())
		{
			first = where + ": " + message;
		}
	}

	void XercesXmlDocument::ParserErrorHandler::warning(const xc::SAXParseException& ex) { reportParseException(ex, false); }
	void XercesXmlDocument::ParserErrorHandler::error(const xc::SAXParseException& ex) { reportParseException(ex, true); }
	void XercesXmlDocument::ParserErrorHandler::fatalError(const xc::SAXParseException& ex) { reportParseException(ex, true); }
	void XercesXmlDocument::ParserErrorHandler::resetErrors() noexcept { first.clear(); }

	xc::InputSource* XercesXmlDocument::SchemaResolver::resolveEntity(xc::XMLResourceIdentifier* resource)
	{
		const bool isSchema = resource && resource->getResourceIdentifierType() == xc::XMLResourceIdentifier::SchemaGrammar && resource->getSystemId();
		// Nothing outside a package is read for a file in it.
		if (!isSchema) { return isInPackage(gameFile) ? fromMemory(nothing, "nothing") : nullptr; }

		const std::string named = xmlChToStr(resource->getSystemId());
		const std::filesystem::path found = findSchema(gameFile, named);
		if (isInPackage(found))
		{
			packedSchema = wholeFile(found).value_or(std::string{});
			return fromMemory(packedSchema, found.string());
		}
		if (!isInPackage(gameFile) && found == std::filesystem::path(gameFile).parent_path() / named)
		{
			return nullptr;
		}

		const StrToXMLCh path(found.string());
		return new xc::LocalFileInputSource(path.value());
	}

	XercesXmlDocument::XercesXmlDocument() noexcept
	{
		try
		{
			xc::XMLPlatformUtils::Initialize("en_US");
			domParser = std::make_unique<XercesLineParser>();
		}
		catch (...)
		{
		}
	}

	XercesXmlDocument::~XercesXmlDocument()
	{
		domParser.reset();
		try
		{
			xc::XMLPlatformUtils::Terminate();
		}
		catch (...)
		{
		}
	}

	bool XercesXmlDocument::load(const std::string& filename)
	{
		// The constructor cannot throw; Xerces failing to start shows up here.
		if (!domParser)
		{
			errorMessage = "Xerces could not start";
			return false;
		}

		parserErrorHandler.resetErrors();
		domParser->lines.clear();
		domParser->setErrorHandler(&parserErrorHandler);
		domParser->setValidationScheme(xc::XercesDOMParser::Val_Auto);
		domParser->setDoNamespaces(true);
		domParser->setDoSchema(true);
		domParser->setValidationConstraintFatal(true);
		schemaResolver.gameFile = filename;
		domParser->setXMLEntityResolver(&schemaResolver);

		try
		{
			if (isInPackage(filename))
			{
				const std::optional<std::string> text = wholeFile(filename);
				if (!text)
				{
					errorMessage = "Failed to open file: " + filename;
					return false;
				}
				const std::unique_ptr<xc::InputSource> source(fromMemory(*text, filename));
				domParser->parse(*source);
			}
			else { domParser->parse(filename.c_str()); }
		}
		// parse() throws for what the error handler never sees, such as a
		// file that cannot be read; the same three catches as Xerces's own
		// samples.
		catch (const xc::XMLException& ex)
		{
			errorMessage = "XML file failed to parse: " + xmlChToStr(ex.getMessage());
			return false;
		}
		catch (const xc::DOMException& ex)
		{
			errorMessage = "XML file failed to parse (DOM error " + std::to_string(ex.code) + "): " + xmlChToStr(ex.getMessage());
			return false;
		}
		catch (const xc::SAXException& ex)
		{
			errorMessage = "XML file failed to parse: " + xmlChToStr(ex.getMessage());
			return false;
		}

		const auto* documentElement = domParser->getDocument() ? domParser->getDocument()->getDocumentElement() : nullptr;

		// Only to read the schema location, which picks the message.
		const XercesXmlNode rootProbe(documentElement);
		const std::string schemaLocation = rootProbe.getAttribute("xsi:noNamespaceSchemaLocation");
		const auto errorCount = domParser->getErrorCount();

		if (errorCount == 0) { return true; }

		errorMessage = !schemaLocation.empty()
			? "XML file failed to validate against the schema"
			: "XML file failed to parse";
		if (!parserErrorHandler.firstError().empty())
		{
			errorMessage += " (" + parserErrorHandler.firstError() + ")";
		}
		return false;
	}

	std::string XercesXmlDocument::getErrorMessage() const
	{
		return errorMessage;
	}

	std::unique_ptr<XmlNode> XercesXmlDocument::getRootElement() const
	{
		if (!domParser || !domParser->getDocument()) { return nullptr; }

		const auto* documentElement = domParser->getDocument()->getDocumentElement();
		return documentElement ? std::make_unique<XercesXmlNode>(documentElement, &domParser->lines) : nullptr;
	}
}
