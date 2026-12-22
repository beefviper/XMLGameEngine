// text.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "xml/text.h"

#include <algorithm>
#include <cctype>
#include <cstdint>
#include <utility>

namespace xge
{
	namespace
	{
		bool isSpace(char c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; }

		bool isNameChar(char c)
		{
			const auto u = static_cast<unsigned char>(c);
			return std::isalnum(u) != 0 || c == '_' || c == '-' || c == '.' || c == ':' || u >= 0x80;
		}

		void appendUtf8(std::string& out, std::uint32_t code)
		{
			if (code < 0x80) { out += static_cast<char>(code); }
			else if (code < 0x800)
			{
				out += static_cast<char>(0xC0 | (code >> 6));
				out += static_cast<char>(0x80 | (code & 0x3F));
			}
			else if (code < 0x10000)
			{
				out += static_cast<char>(0xE0 | (code >> 12));
				out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
				out += static_cast<char>(0x80 | (code & 0x3F));
			}
			else
			{
				out += static_cast<char>(0xF0 | (code >> 18));
				out += static_cast<char>(0x80 | ((code >> 12) & 0x3F));
				out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
				out += static_cast<char>(0x80 | (code & 0x3F));
			}
		}

		// Text as meant: the five named entities and numbered ones read.
		std::string decoded(const std::string& raw)
		{
			std::string out;
			out.reserve(raw.size());
			for (std::size_t i = 0; i < raw.size(); ++i)
			{
				if (raw[i] != '&')
				{
					out += raw[i];
					continue;
				}
				const std::size_t semi = raw.find(';', i);
				if (semi == std::string::npos)
				{
					out += raw[i];
					continue;
				}
				const std::string name = raw.substr(i + 1, semi - i - 1);
				if (name == "amp") { out += '&'; }
				else if (name == "lt") { out += '<'; }
				else if (name == "gt") { out += '>'; }
				else if (name == "quot") { out += '"'; }
				else if (name == "apos") { out += '\''; }
				else if (name.size() > 1 && name[0] == '#')
				{
					const bool hex = name[1] == 'x' || name[1] == 'X';
					const std::string digits = name.substr(hex ? 2 : 1);
					std::uint32_t code = 0;
					try { code = static_cast<std::uint32_t>(std::stoul(digits, nullptr, hex ? 16 : 10)); }
					catch (...) { out += raw.substr(i, semi - i + 1); i = semi; continue; }
					appendUtf8(out, code);
				}
				else
				{
					out += raw.substr(i, semi - i + 1);
				}
				i = semi;
			}
			return out;
		}
	}

	XmlText::XmlText(std::string text)
	{
		read(std::move(text));
	}

	bool XmlText::read(std::string text)
	{
		std::vector<Node> found;
		std::vector<std::size_t> top;
		std::vector<std::size_t> open;
		std::string why;
		int line = 1;
		std::size_t counted = 0;
		const auto lineAt = [&](std::size_t at)
		{
			for (; counted < at && counted < text.size(); ++counted)
			{
				if (text[counted] == '\n') { ++line; }
			}
			return line;
		};
		const auto add = [&](Node node)
		{
			const std::size_t index = found.size();
			node.line = lineAt(node.start);
			if (open.empty()) { top.push_back(index); }
			else
			{
				node.parent = open.back();
				found[open.back()].children.push_back(index);
			}
			found.push_back(std::move(node));
			return index;
		};
		const auto fail = [&](const std::string& message, std::size_t at)
		{
			why = message + " (line " + std::to_string(lineAt(at)) + ")";
			return false;
		};
		const auto parse = [&]() -> bool
		{
			std::size_t pos = 0;
			while (pos < text.size())
			{
				if (text[pos] != '<')
				{
					const std::size_t next = std::min(text.find('<', pos), text.size());
					Node node;
					node.kind = Node::Kind::Text;
					node.start = pos;
					node.end = next;
					node.value = decoded(text.substr(pos, next - pos));
					add(std::move(node));
					pos = next;
					continue;
				}
				const auto special = [&](const char* opening, const char* closing, Node::Kind kind) -> bool
				{
					const std::size_t openLength = std::char_traits<char>::length(opening);
					const std::size_t close = text.find(closing, pos + openLength);
					if (close == std::string::npos) { return fail(std::string("no ") + closing + " to end " + opening, pos); }
					Node node;
					node.kind = kind;
					node.start = pos;
					node.end = close + std::char_traits<char>::length(closing);
					node.value = text.substr(pos + openLength, close - pos - openLength);
					add(std::move(node));
					pos = found.back().end;
					return true;
				};
				if (text.compare(pos, 4, "<!--") == 0) { if (!special("<!--", "-->", Node::Kind::Comment)) { return false; } continue; }
				if (text.compare(pos, 9, "<![CDATA[") == 0) { if (!special("<![CDATA[", "]]>", Node::Kind::CData)) { return false; } continue; }
				if (text.compare(pos, 2, "<?") == 0) { if (!special("<?", "?>", Node::Kind::Other)) { return false; } continue; }
				if (text.compare(pos, 2, "<!") == 0) { if (!special("<!", ">", Node::Kind::Other)) { return false; } continue; }

				if (text.compare(pos, 2, "</") == 0)
				{
					std::size_t at = pos + 2;
					const std::size_t nameStart = at;
					while (at < text.size() && isNameChar(text[at])) { ++at; }
					const std::string name = text.substr(nameStart, at - nameStart);
					while (at < text.size() && isSpace(text[at])) { ++at; }
					if (at >= text.size() || text[at] != '>') { return fail("</" + name + " is not closed with >", pos); }
					if (open.empty()) { return fail("</" + name + "> closes nothing", pos); }
					Node& element = found[open.back()];
					if (element.name != name) { return fail("</" + name + "> where </" + element.name + "> was due", pos); }
					element.closeStart = pos;
					element.end = at + 1;
					open.pop_back();
					pos = at + 1;
					continue;
				}

				// A start tag and its attributes.
				Node node;
				node.kind = Node::Kind::Element;
				node.start = pos;
				std::size_t at = pos + 1;
				while (at < text.size() && isNameChar(text[at])) { ++at; }
				node.name = text.substr(pos + 1, at - pos - 1);
				if (node.name.empty()) { return fail("a < that starts no tag", pos); }
				for (;;)
				{
					while (at < text.size() && isSpace(text[at])) { ++at; }
					if (at >= text.size()) { return fail("<" + node.name + " is not closed", pos); }
					if (text[at] == '>' || text.compare(at, 2, "/>") == 0) { break; }
					Attribute attribute;
					attribute.start = at;
					while (at < text.size() && isNameChar(text[at])) { ++at; }
					attribute.name = text.substr(attribute.start, at - attribute.start);
					if (attribute.name.empty()) { return fail("a stray character in <" + node.name + ">", at); }
					while (at < text.size() && isSpace(text[at])) { ++at; }
					if (at >= text.size() || text[at] != '=') { return fail(attribute.name + " in <" + node.name + "> has no =", at); }
					++at;
					while (at < text.size() && isSpace(text[at])) { ++at; }
					if (at >= text.size() || (text[at] != '"' && text[at] != '\'')) { return fail(attribute.name + " in <" + node.name + "> has no quoted value", at); }
					const char quote = text[at];
					attribute.valueStart = at + 1;
					const std::size_t close = text.find(quote, attribute.valueStart);
					if (close == std::string::npos) { return fail(attribute.name + " in <" + node.name + "> never ends", at); }
					attribute.valueEnd = close;
					attribute.value = decoded(text.substr(attribute.valueStart, close - attribute.valueStart));
					node.attributes.push_back(std::move(attribute));
					at = close + 1;
				}
				if (text[at] == '/')
				{
					node.closesItself = true;
					node.openEnd = at + 2;
					node.closeStart = at + 2;
					node.end = at + 2;
					add(std::move(node));
					pos = at + 2;
					continue;
				}
				node.openEnd = at + 1;
				const std::size_t index = add(std::move(node));
				open.push_back(index);
				pos = at + 1;
			}
			if (!open.empty()) { return fail("<" + found[open.back()].name + "> is never closed", found[open.back()].start); }
			return true;
		};

		if (!parse())
		{
			problem = why;
			return false;
		}
		std::optional<std::size_t> rootFound;
		for (const std::size_t index : top)
		{
			if (found[index].kind == Node::Kind::Text)
			{
				const std::string& value = found[index].value;
				if (std::any_of(value.begin(), value.end(), [](char c) { return !isSpace(c); }))
				{
					problem = "text outside the root element (line " + std::to_string(found[index].line) + ")";
					return false;
				}
			}
			if (found[index].kind != Node::Kind::Element) { continue; }
			if (rootFound)
			{
				problem = "a second root element <" + found[index].name + "> (line " + std::to_string(found[index].line) + ")";
				return false;
			}
			rootFound = index;
		}
		if (!rootFound)
		{
			problem = "no root element";
			return false;
		}

		source = std::move(text);
		all = std::move(found);
		topLevel = std::move(top);
		rootIndex = *rootFound;
		problem.clear();
		return true;
	}

	std::vector<std::size_t> XmlText::elements(std::size_t index) const
	{
		std::vector<std::size_t> out;
		for (const std::size_t child : all.at(index).children)
		{
			if (all[child].kind == Node::Kind::Element) { out.push_back(child); }
		}
		return out;
	}

	std::string XmlText::textOf(std::size_t index) const
	{
		std::string out;
		for (const std::size_t child : all.at(index).children)
		{
			if (all[child].kind == Node::Kind::Text || all[child].kind == Node::Kind::CData) { out += all[child].value; }
		}
		return out;
	}

	bool XmlText::holdsElements(std::size_t index) const
	{
		return !elements(index).empty();
	}

	std::vector<std::size_t> XmlText::pathOf(std::size_t index) const
	{
		std::vector<std::size_t> path;
		for (std::optional<std::size_t> at = index; at; at = all[*at].parent)
		{
			const std::vector<std::size_t>& siblings = all[*at].parent ? all[*all[*at].parent].children : topLevel;
			path.push_back(static_cast<std::size_t>(std::find(siblings.begin(), siblings.end(), *at) - siblings.begin()));
		}
		std::reverse(path.begin(), path.end());
		return path;
	}

	std::optional<std::size_t> XmlText::at(const std::vector<std::size_t>& path) const
	{
		if (path.empty() || path[0] >= topLevel.size()) { return std::nullopt; }
		std::size_t here = topLevel[path[0]];
		for (std::size_t i = 1; i < path.size(); ++i)
		{
			if (path[i] >= all[here].children.size()) { return std::nullopt; }
			here = all[here].children[path[i]];
		}
		return here;
	}

	std::string XmlText::escaped(const std::string& value, bool inAttribute)
	{
		std::string out;
		out.reserve(value.size());
		for (const char c : value)
		{
			if (c == '&') { out += "&amp;"; }
			else if (c == '<') { out += "&lt;"; }
			else if (c == '>' && !inAttribute) { out += "&gt;"; }
			else if (c == '"' && inAttribute) { out += "&quot;"; }
			else { out += c; }
		}
		return out;
	}

	std::string XmlText::newline() const
	{
		return source.find("\r\n") != std::string::npos ? "\r\n" : "\n";
	}

	std::size_t XmlText::lineStart(std::size_t at) const
	{
		const std::size_t before = at == 0 ? std::string::npos : source.rfind('\n', at - 1);
		return before == std::string::npos ? 0 : before + 1;
	}

	std::string XmlText::indentOf(std::size_t index) const
	{
		const std::size_t from = lineStart(all.at(index).start);
		const std::string lead = source.substr(from, all[index].start - from);
		return std::all_of(lead.begin(), lead.end(), [](char c) { return c == ' ' || c == '\t'; }) ? lead : std::string{};
	}

	std::string XmlText::indentUnit() const
	{
		const std::vector<std::size_t> inner = all.empty() ? std::vector<std::size_t>{} : elements(rootIndex);
		if (!inner.empty())
		{
			const std::string outer = indentOf(rootIndex);
			const std::string first = indentOf(inner.front());
			if (first.size() > outer.size()) { return first.substr(outer.size()); }
		}
		return "  ";
	}

	bool XmlText::replace(std::size_t from, std::size_t to, const std::string& with)
	{
		std::string changed = source.substr(0, from) + with + source.substr(to);
		return read(std::move(changed));
	}

	bool XmlText::setAttribute(std::size_t element, const std::string& name, const std::string& value)
	{
		if (element >= all.size() || all[element].kind != Node::Kind::Element) { return false; }
		const Node& node = all[element];
		std::string written = escaped(value, true);
		for (const Attribute& attribute : node.attributes)
		{
			if (attribute.name != name) { continue; }
			if (source[attribute.valueEnd] == '\'')
			{
				std::string apostrophes;
				for (const char c : written) { apostrophes += c == '\'' ? std::string("&apos;") : std::string(1, c); }
				written = apostrophes;
			}
			return replace(attribute.valueStart, attribute.valueEnd, written);
		}
		const std::size_t after = node.attributes.empty() ? node.start + 1 + node.name.size() : node.attributes.back().valueEnd + 1;
		return replace(after, after, " " + name + "=\"" + written + "\"");
	}

	bool XmlText::removeAttribute(std::size_t element, const std::string& name)
	{
		if (element >= all.size() || all[element].kind != Node::Kind::Element) { return false; }
		for (const Attribute& attribute : all[element].attributes)
		{
			if (attribute.name != name) { continue; }
			std::size_t from = attribute.start;
			while (from > 0 && isSpace(source[from - 1])) { --from; }
			return replace(from, attribute.valueEnd + 1, "");
		}
		return false;
	}

	bool XmlText::setText(std::size_t element, const std::string& given)
	{
		if (element >= all.size()) { return false; }
		const Node& node = all[element];
		// A value over several lines is written with the file's own line ends.
		std::string value;
		const std::string nl = newline();
		for (const char c : given)
		{
			if (c == '\r') { continue; }
			if (c == '\n') { value += nl; } else { value += c; }
		}
		switch (node.kind)
		{
		case Node::Kind::Text:
			return replace(node.start, node.end, escaped(value, false));
		case Node::Kind::Comment:
			if (value.find("--") != std::string::npos || (!value.empty() && value.back() == '-')) { return false; }
			return replace(node.start + 4, node.end - 3, value);
		case Node::Kind::CData:
			if (value.find("]]>") != std::string::npos) { return false; }
			return replace(node.start + 9, node.end - 3, value);
		case Node::Kind::Other:
			return false;
		case Node::Kind::Element:
			break;
		}
		if (node.closesItself)
		{
			if (value.empty()) { return true; }
			std::size_t tagEnd = node.end - 2;
			while (tagEnd > node.start && isSpace(source[tagEnd - 1])) { --tagEnd; }
			return replace(tagEnd, node.end, ">" + escaped(value, false) + "</" + node.name + ">");
		}
		return replace(node.openEnd, node.closeStart, escaped(value, false));
	}

	bool XmlText::insert(std::size_t element, std::optional<std::size_t> before, const std::string& xml)
	{
		if (element >= all.size() || all[element].kind != Node::Kind::Element) { return false; }
		const Node& node = all[element];
		const std::string nl = newline();
		const std::vector<std::size_t> inner = elements(element);
		const std::string outer = indentOf(element);
		const std::string indent = inner.empty() ? outer + indentUnit() : indentOf(inner.front());

		// The XML's lines after the first indented as the first is.
		std::string lines;
		for (std::size_t i = 0; i < xml.size(); ++i)
		{
			if (xml[i] == '\r') { continue; }
			if (xml[i] == '\n') { lines += nl + indent; continue; }
			lines += xml[i];
		}

		if (node.closesItself)
		{
			std::size_t tagEnd = node.end - 2;
			while (tagEnd > node.start && isSpace(source[tagEnd - 1])) { --tagEnd; }
			return replace(tagEnd, node.end, ">" + nl + indent + lines + nl + outer + "</" + node.name + ">");
		}
		if (before)
		{
			if (*before >= all.size() || all[*before].parent != element) { return false; }
			const std::size_t start = all[*before].start;
			const std::size_t line = lineStart(start);
			const bool ownLine = !indentOf(*before).empty() || line == start;
			if (ownLine) { return replace(line, line, indent + lines + nl); }
			return replace(start, start, lines);
		}
		const std::size_t closing = node.closeStart;
		const std::size_t line = lineStart(closing);
		const std::string lead = source.substr(line, closing - line);
		const bool ownLine = line > node.openEnd && std::all_of(lead.begin(), lead.end(), [](char c) { return c == ' ' || c == '\t'; });
		if (ownLine) { return replace(line, line, indent + lines + nl); }
		return replace(closing, closing, nl + indent + lines + nl + outer);
	}

	bool XmlText::remove(std::size_t index)
	{
		if (index >= all.size() || index == rootIndex) { return false; }
		const Node& node = all[index];
		std::size_t from = node.start;
		std::size_t to = node.end;
		const std::size_t line = lineStart(from);
		std::size_t after = to;
		while (after < source.size() && (source[after] == ' ' || source[after] == '\t')) { ++after; }
		const bool aloneBefore = line == from || !indentOf(index).empty();
		const bool aloneAfter = after >= source.size() || source[after] == '\r' || source[after] == '\n';
		if (aloneBefore && aloneAfter)
		{
			from = line;
			to = after;
			if (to < source.size() && source[to] == '\r') { ++to; }
			if (to < source.size() && source[to] == '\n') { ++to; }
		}
		return replace(from, to, "");
	}

	bool XmlText::move(std::size_t index, int by)
	{
		if (index >= all.size() || !all[index].parent || (by != -1 && by != 1)) { return false; }
		const std::vector<std::size_t> siblings = elements(*all[index].parent);
		const auto here = std::find(siblings.begin(), siblings.end(), index);
		if (here == siblings.end()) { return false; }
		if ((by < 0 && here == siblings.begin()) || (by > 0 && here + 1 == siblings.end())) { return false; }
		const Node& first = all[by < 0 ? *(here - 1) : *here];
		const Node& second = all[by < 0 ? *here : *(here + 1)];
		const std::string a = source.substr(first.start, first.end - first.start);
		const std::string between = source.substr(first.end, second.start - first.end);
		const std::string b = source.substr(second.start, second.end - second.start);
		return replace(first.start, second.end, b + between + a);
	}

	bool XmlText::duplicate(std::size_t index)
	{
		if (index >= all.size() || all[index].kind != Node::Kind::Element || !all[index].parent) { return false; }
		const Node& node = all[index];
		const std::string indent = indentOf(index);
		const std::string nl = newline();
		const std::string copy = source.substr(node.start, node.end - node.start);
		if (indent.empty() && lineStart(node.start) != node.start) { return replace(node.end, node.end, copy); }
		return replace(node.end, node.end, nl + indent + copy);
	}

	std::string XmlText::written(std::size_t index) const
	{
		const Node& node = all.at(index);
		return source.substr(node.start, node.end - node.start);
	}
}
