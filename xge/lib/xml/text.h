// text.h
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#pragma once

#include <cstddef>
#include <optional>
#include <string>
#include <vector>

namespace xge
{
	// A game file as it is written, to be edited (xgegui's tree): every
	// element, attribute, text and comment, each knowing where in the text it
	// stands. An edit changes only its own few characters and reads the text
	// again, so comments, spacing and the order of attributes stay as the
	// author wrote them. No XML library: it reads only what a game file holds
	// (elements, attributes, text, comments, CDATA, the declaration).
	class XmlText
	{
	public:
		struct Attribute
		{
			std::string name;
			std::string value;        // as meant: &amp; read as &
			std::size_t start = 0;    // where its name starts
			std::size_t valueStart = 0;
			std::size_t valueEnd = 0; // inside the quotes
		};

		struct Node
		{
			enum class Kind { Element, Text, Comment, CData, Other };
			Kind kind = Kind::Element;
			std::string name;          // an element's tag
			std::string value;         // text, a comment's or CDATA's content, as meant
			std::vector<Attribute> attributes;
			std::size_t start = 0;     // its first character
			std::size_t end = 0;       // just past its last
			std::size_t openEnd = 0;   // an element: just past its start tag
			std::size_t closeStart = 0;// an element: where its end tag starts (= end when it closes itself)
			bool closesItself = false;
			std::optional<std::size_t> parent;
			std::vector<std::size_t> children;
			int line = 1;
		};

		XmlText() = default;
		explicit XmlText(std::string text);

		// Reads another text in place of this one; false, with error(), when
		// it is not a well-formed file (the old text is kept then).
		bool read(std::string text);
		const std::string& error() const noexcept { return problem; }

		const std::string& text() const noexcept { return source; }
		const std::vector<Node>& nodes() const noexcept { return all; }
		const Node& node(std::size_t index) const { return all.at(index); }
		// The root element; nodes() is empty when nothing was read.
		std::size_t root() const noexcept { return rootIndex; }

		// The elements among a node's children.
		std::vector<std::size_t> elements(std::size_t index) const;
		// The text an element holds directly, as meant, its text children
		// joined; "" for none.
		std::string textOf(std::size_t index) const;
		// Whether it holds elements as well as, or instead of, text.
		bool holdsElements(std::size_t index) const;

		// A node's place as indices among its parent's children from the
		// root, which outlives an edit; and the node at such a place.
		std::vector<std::size_t> pathOf(std::size_t index) const;
		std::optional<std::size_t> at(const std::vector<std::size_t>& path) const;

		// The edits. Each changes the text and reads it again; node indices
		// from before it no longer hold. False when it cannot be made (an
		// index that is no element, a value that would not read back).
		bool setAttribute(std::size_t element, const std::string& name, const std::string& value);
		bool removeAttribute(std::size_t element, const std::string& name);
		// Its whole content becomes this text (any elements in it go); or a
		// text, comment or CDATA node's own text.
		bool setText(std::size_t element, const std::string& value);
		// XML put in as a child, before the child node `before`, or last;
		// indented as its neighbours are.
		bool insert(std::size_t element, std::optional<std::size_t> before, const std::string& xml);
		bool remove(std::size_t index);
		// One place up (-1) or down (1) among its parent's elements: the two
		// swap places, what lies between them staying.
		bool move(std::size_t index, int by);
		// A copy of an element put in just after it.
		bool duplicate(std::size_t index);
		// The node's own text, as written.
		std::string written(std::size_t index) const;

		static std::string escaped(const std::string& value, bool inAttribute);
		// The white space one level of the file is indented by.
		std::string indentUnit() const;

	private:
		bool replace(std::size_t from, std::size_t to, const std::string& with);
		// The white space a node's line starts with, when only white space
		// comes before it on its line; else "".
		std::string indentOf(std::size_t index) const;
		std::string newline() const;
		std::size_t lineStart(std::size_t at) const;
		std::vector<std::size_t> topLevel;

		std::string source;
		std::vector<Node> all;
		std::size_t rootIndex = 0;
		std::string problem;
	};
}
