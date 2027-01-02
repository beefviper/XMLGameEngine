// merge.cpp
// XML Game Engine
// author: beefviper
// date: Oct 25, 2026

#include "load/merge.h"

#include "load/spelling.h"

#include <algorithm>
#include <cstddef>
#include <functional>
#include <iterator>
#include <map>
#include <set>
#include <stdexcept>

namespace xge
{
	namespace
	{
		[[noreturn]] void fail(const std::string& where, const std::string& message)
		{
			throw std::runtime_error(where + ": " + message);
		}

		using Made = std::shared_ptr<Element>;

		// An element as an XmlNode: it, and where it stands among its
		// parent's children, for getNextSibling().
		class ElementNode : public XmlNode
		{
		public:
			ElementNode(ElementPtr element, ElementPtr above, std::size_t at) :
				self(std::move(element)), parent(std::move(above)), index(at)
			{
			}

			std::string getName() const override { return self->name; }
			std::string getAttribute(const std::string& key) const override { return self->attribute(key); }
			std::vector<std::pair<std::string, std::string>> getAttributes() const override { return self->attributes; }
			std::string getText() const override { return self->text; }
			int line() const override { return self->line; }

			const ElementPtr& element() const { return self; }

			std::unique_ptr<XmlNode> getFirstChild() const override
			{
				if (self->children.empty()) { return nullptr; }
				return std::make_unique<ElementNode>(self->children.front(), self, 0);
			}

			std::unique_ptr<XmlNode> getNextSibling() const override
			{
				if (!parent || index + 1 >= parent->children.size()) { return nullptr; }
				return std::make_unique<ElementNode>(parent->children[index + 1], parent, index + 1);
			}

		private:
			ElementPtr self;
			ElementPtr parent;
			std::size_t index;
		};

		void setAttribute(Element& element, const std::string& key, const std::string& value)
		{
			for (auto& [name, existing] : element.attributes)
			{
				if (name == key)
				{
					existing = value;
					return;
				}
			}
			element.attributes.emplace_back(key, value);
		}

		void dropAttribute(Element& element, const std::string& key)
		{
			element.attributes.erase(std::remove_if(element.attributes.begin(), element.attributes.end(),
				[&](const auto& attribute) { return attribute.first == key; }), element.attributes.end());
		}

		using Children = std::vector<ElementPtr>;

		bool isLayout(const std::string& tag)
		{
			return tag == "member" || tag == "row" || tag == "column" || tag == "cell";
		}

		// How a child meets base's like it, by the tag of what holds it:
		//   Whole  by tag and name, taking its place whole (sprite, animation)
		//   Deep   by tag and name, changing it the same way (group, object)
		//   Named  by tag and name, a name="" never matching (variable, action, timer)
		//   Inner  by tag, its own children merged (position, variables, collisions...)
		//   Tag    every one of a tag in place of every one of base's
		//   All    every one of the kind in place of every one of base's, at the end
		//          (member, row, column, cell; solid)
		//   Added  after base's (collision)
		//   Deed   by tag, deed and class, taking its place whole (told)
		enum class Match { Whole, Deep, Named, Inner, Tag, All, Added, Deed };

		Match matchOf(const std::string& parent, const std::string& tag)
		{
			if (parent == "variables" || parent == "actions" || parent == "timers") { return Match::Named; }
			if (parent == "collisions")
			{
				if (tag == "collision") { return Match::Added; }
				return tag == "solid" || tag == "hitbox" ? Match::All : Match::Tag;
			}
			if (parent == "position" || parent == "velocity" || parent == "acceleration" || parent == "pivot" || parent == "padding" || parent == "flow" || parent == "gravity" || parent == "tie") { return Match::Tag; }
			if (tag == "hears") { return Match::Added; }
			if (tag == "told") { return Match::Deed; }
			if (parent == "map" && tag == "view") { return Match::Named; }
			if (tag == "sprite" || tag == "animation") { return Match::Whole; }
			if (tag == "group" || tag == "object") { return Match::Deep; }
			if (tag == "position" || tag == "velocity" || tag == "acceleration" || tag == "pivot" || tag == "padding"
				|| tag == "variables" || tag == "actions" || tag == "timers" || tag == "collisions" || tag == "tie") { return Match::Inner; }
			return isLayout(tag) ? Match::All : Match::Tag;
		}

		// Tags that are one setting: <ready /> written over a <waiting /> takes
		// its place, as a tag does its own, and so does one kind of <tie> another.
		bool alike(const std::string& one, const std::string& other)
		{
			const auto kind = [](const std::string& tag)
			{
				if (tag == "ready") { return std::string("waiting"); }
				return tag == "rod" || tag == "spring" || tag == "rope" ? std::string("pin") : tag;
			};
			return kind(one) == kind(other);
		}

		bool sameKind(Match match, const ElementPtr& one, const ElementPtr& other)
		{
			if (match == Match::All && isLayout(one->name)) { return isLayout(other->name); }
			if (!alike(one->name, other->name)) { return false; }
			if (match == Match::Whole || match == Match::Deep || match == Match::Named) { return one->attribute("name") == other->attribute("name"); }
			if (match == Match::Deed) { return one->attribute("deed") == other->attribute("deed") && one->attribute("class") == other->attribute("class"); }
			return true;
		}

		// The last of `children` like `child`, or nothing.
		ElementPtr lastLike(Match match, const Children& children, const ElementPtr& child)
		{
			if (match == Match::Named && child->attribute("name").empty()) { return nullptr; }
			for (auto each = children.rbegin(); each != children.rend(); ++each)
			{
				if (sameKind(match, *each, child)) { return *each; }
			}
			return nullptr;
		}

		// The children of `parent` (its tag), base's changed by over's: base's
		// in order, each in place or changed by over's like it, then over's
		// that took no place (of those alike, only the last).
		Children mergeChildren(const std::string& parent, const Children& base, const Children& over, const std::string& where)
		{
			Children made;
			for (std::size_t i = 0; i < base.size(); ++i)
			{
				const ElementPtr& child = base[i];
				const Match match = matchOf(parent, child->name);
				const ElementPtr like = lastLike(match, over, child);
				if (match == Match::Whole && like) { made.push_back(like); continue; }
				if ((match == Match::Named || match == Match::Deed) && like) { made.push_back(like); continue; }
				if ((match == Match::Deep || match == Match::Inner) && like) { made.push_back(changed(child, like, where + " > <" + child->name + ">")); continue; }
				if (match == Match::All && like) { continue; }
				if (match == Match::Tag && like)
				{
					// all of over's of the tag, where base's first of it was
					const bool first = std::none_of(base.begin(), base.begin() + static_cast<std::ptrdiff_t>(i), [&](const ElementPtr& each) { return alike(each->name, child->name); });
					if (first)
					{
						for (const ElementPtr& each : over) { if (alike(each->name, child->name)) { made.push_back(each); } }
					}
					continue;
				}
				made.push_back(child);
			}
			for (std::size_t i = 0; i < over.size(); ++i)
			{
				const ElementPtr& child = over[i];
				const Match match = matchOf(parent, child->name);
				if (match == Match::All || match == Match::Added) { made.push_back(child); continue; }
				if (match == Match::Tag)
				{
					if (std::none_of(base.begin(), base.end(), [&](const ElementPtr& each) { return alike(each->name, child->name); })) { made.push_back(child); }
					continue;
				}
				if (match == Match::Named && child->attribute("name").empty()) { made.push_back(child); continue; }
				const bool inBase = lastLike(match, base, child) != nullptr;
				const bool later = std::any_of(over.begin() + static_cast<std::ptrdiff_t>(i) + 1, over.end(), [&](const ElementPtr& each) { return sameKind(match, each, child); });
				if (!inBase && !later) { made.push_back(child); }
			}
			return made;
		}

		bool holdsMember(const ElementPtr& element, const std::string& member)
		{
			for (const ElementPtr& child : element->children)
			{
				if (child->name == "member" && child->attribute("name") == member) { return true; }
				if (child->name == "group" && holdsMember(child, member)) { return true; }
			}
			return false;
		}

		bool holdsGroup(const ElementPtr& element, const std::string& group)
		{
			for (const ElementPtr& child : element->children)
			{
				if (child->name == "group" && (child->attribute("name") == group || holdsGroup(child, group))) { return true; }
			}
			return false;
		}

		// The group with `over` changing the group inside it called `group`.
		ElementPtr changedInner(const ElementPtr& holder, const std::string& group, const ElementPtr& over, const std::string& where)
		{
			Made made = std::make_shared<Element>(*holder);
			for (ElementPtr& child : made->children)
			{
				if (child->name != "group") { continue; }
				if (child->attribute("name") == group) { child = changed(child, over, where); }
				else if (holdsGroup(child, group)) { child = changedInner(child, group, over, where); }
			}
			return made;
		}

		// The group with that member alone in it (and the groups inside it
		// that lead to it); nothing when it has no member of that name.
		ElementPtr onlyMember(const ElementPtr& group, const std::string& member)
		{
			Made made = std::make_shared<Element>(*group);
			made->children.clear();
			bool found = false;
			for (const ElementPtr& child : group->children)
			{
				if (child->name == "member")
				{
					if (child->attribute("name") != member) { continue; }
					found = true;
				}
				else if (child->name == "group")
				{
					ElementPtr inner = onlyMember(child, member);
					if (!inner) { continue; }
					made->children.push_back(inner);
					found = true;
					continue;
				}
				made->children.push_back(child);
			}
			return found ? ElementPtr(made) : nullptr;
		}

		// The group with `over` changing its member `member`: what a member
		// can have (sprites, animations, position, velocity) in the member,
		// the rest, when `asGroup`, in the group that holds it. `rename` is
		// the member's new name ("" to keep it).
		ElementPtr changedMember(const ElementPtr& group, const std::string& member, const ElementPtr& over, bool asGroup, const std::string& rename, const std::string& where)
		{
			Made own = std::make_shared<Element>();
			own->name = "member";
			if (!rename.empty() && rename != member) { own->attributes.emplace_back("name", rename); }
			Made rest = std::make_shared<Element>();
			rest->name = "group";
			for (const auto& [key, value] : over->attributes)
			{
				if (key != "name" && key != "from") { rest->attributes.emplace_back(key, value); }
			}
			for (const ElementPtr& child : over->children)
			{
				const std::string& tag = child->name;
				if (tag == "sprite" || tag == "animation" || tag == "position" || tag == "velocity") { own->children.push_back(child); }
				else { rest->children.push_back(child); }
			}
			if (!asGroup && (!rest->children.empty() || !rest->attributes.empty()))
			{
				fail(where, "changes '" + member + "', a member of group '" + group->attribute("name")
					+ "', and a member changes only its <sprite>s, <animation>s, <position> and <velocity>; change the group, or take the member on its own from the top-level <objects>");
			}

			const auto apply = [&](const auto& self, const ElementPtr& holder) -> ElementPtr
			{
				Made made = std::make_shared<Element>(*holder);
				bool here = false;
				for (ElementPtr& child : made->children)
				{
					if (child->name == "member" && child->attribute("name") == member)
					{
						child = changed(child, own, where);
						here = true;
					}
					else if (child->name == "group" && holdsMember(child, member))
					{
						child = self(self, child);
					}
				}
				if (here && (!rest->children.empty() || !rest->attributes.empty())) { return changed(made, rest, where); }
				return made;
			};
			return apply(apply, group);
		}

		// `taken` holds the sets already looked in, so one that takes itself
		// (a path that follows itself) is looked in once.
		void collect(const ElementPtr& element, const Kit& kit, std::set<std::string>& names, std::set<std::pair<std::string, std::string>>& taken)
		{
			const auto look = [&](const std::string& tag, const std::string& name)
			{
				const ElementPtr set = kit.setOf(tag, name);
				if (set && taken.emplace(tag, name).second) { collect(set, kit, names, taken); }
			};
			const std::string& tag = element->name;
			if (tag == "spawn" || tag == "fire")
			{
				if (const std::string object = element->attribute("object"); !object.empty()) { names.insert(object); }
			}
			else if (tag == "follow") { look("path", element->attribute("path")); }
			for (const ElementPtr& child : element->children) { collect(child, kit, names, taken); }
		}
	}

	std::string Element::attribute(const std::string& key) const
	{
		for (const auto& [each, value] : attributes)
		{
			if (each == key) { return value; }
		}
		return {};
	}

	ElementPtr copyElement(const XmlNode& node)
	{
		Made made = std::make_shared<Element>();
		made->name = node.getName();
		made->attributes = node.getAttributes();
		made->text = node.getText();
		made->line = node.line();
		for (std::unique_ptr<XmlNode> child = node.getFirstChild(); child != nullptr; child = child->getNextSibling())
		{
			made->children.push_back(copyElement(*child));
		}
		return made;
	}

	ElementPtr elementOf(const XmlNode& node)
	{
		if (const auto* view = dynamic_cast<const ElementNode*>(&node)) { return view->element(); }
		return copyElement(node);
	}

	std::unique_ptr<XmlNode> viewOf(const ElementPtr& element)
	{
		return std::make_unique<ElementNode>(element, nullptr, 0);
	}

	ElementPtr withComputers(const ElementPtr& game)
	{
		// Each computer's <rules> and <manner>, with what one written from=
		// another leaves out taken from that one.
		struct Written
		{
			ElementPtr rules;
			std::map<std::string, std::string> manner;
			bool searches = false;
		};
		std::map<std::string, Written> computers;
		for (const ElementPtr& child : game->children)
		{
			if (child->name != "computers") { continue; }
			for (const ElementPtr& computer : child->children)
			{
				if (computer->name != "computer") { continue; }
				Written written;
				if (const std::string from = computer->attribute("from"); !from.empty())
				{
					const auto base = computers.find(from);
					if (base != computers.end()) { written = base->second; }
				}
				for (const ElementPtr& part : computer->children)
				{
					if (part->name == "rules") { written.rules = part; }
					if (part->name == "lookahead")
					{
						if (!part->attribute("method").empty()) { written.searches = true; }
						for (const ElementPtr& each : part->children) { written.searches = written.searches || each->name == "depth" || each->name == "games"; }
					}
					if (part->name != "manner") { continue; }
					for (const ElementPtr& each : part->children) { written.manner[each->name] = each->text; }
				}
				computers[computer->attribute("name")] = std::move(written);
			}
		}

		// The names of every look an object of that name has, anywhere in the
		// file (a piece it is taken from= included).
		std::function<void(const ElementPtr&, const std::string&, std::set<std::string>&)> looksNamed;
		looksNamed = [&](const ElementPtr& element, const std::string& name, std::set<std::string>& looks)
		{
			for (const ElementPtr& child : element->children)
			{
				if (child->name == "object" && child->attribute("name") == name)
				{
					for (const ElementPtr& part : child->children)
					{
						if (part->name == "sprite" && !part->attribute("name").empty()) { looks.insert(part->attribute("name")); }
					}
					if (const std::string from = child->attribute("from"); !from.empty() && from != name) { looksNamed(game, from, looks); }
				}
				looksNamed(child, name, looks);
			}
		};

		// <think by="level">: the computer the object `level`'s look names,
		// written out as a <think computer> under a test of each such look.
		std::function<ElementPtr(const ElementPtr&)> chosenBy = [&](const ElementPtr& element) -> ElementPtr
		{
			Children children;
			bool any = false;
			for (const ElementPtr& child : element->children)
			{
				const std::string by = child->name == "think" ? child->attribute("by") : std::string();
				if (by.empty())
				{
					children.push_back(chosenBy(child));
					any = any || children.back() != child;
					continue;
				}
				const std::string where = "<think by=\"" + by + "\">";
				if (!child->attribute("computer").empty()) { fail(where, "names its computer by an object's look, so no computer= beside it"); }
				std::set<std::string> looks;
				looksNamed(game, by, looks);
				bool named = false;
				for (const std::string& look : looks)
				{
					const auto computer = computers.find(look);
					if (computer == computers.end()) { continue; }
					if (!computer->second.rules && !computer->second.searches)
					{
						fail(where, "'" + by + "' looks like '" + look + "', a computer that looks ahead in <seconds>, which plays only named straight in a state's <computer>");
					}
					Made think = std::make_shared<Element>(*child);
					think->attributes.erase(std::remove_if(think->attributes.begin(), think->attributes.end(), [](const auto& each) { return each.first == "by"; }), think->attributes.end());
					setAttribute(*think, "computer", look);
					Made test = std::make_shared<Element>();
					test->name = "condition";
					test->line = child->line;
					setAttribute(*test, "object", by);
					setAttribute(*test, "sprite", look);
					test->children.push_back(ElementPtr(think));
					children.push_back(ElementPtr(test));
					named = true;
				}
				if (!named) { fail(where, "'" + by + "' has no look named for a computer of the <computers>"); }
				any = true;
			}
			if (!any) { return element; }
			Made made = std::make_shared<Element>(*element);
			made->children = std::move(children);
			return ElementPtr(made);
		};

		// A state's <computer>: each <think computer="..."> naming one with
		// <rules> is those rules, and the <computer> says whose manner paces them.
		const auto inState = [&](const ElementPtr& written) -> ElementPtr
		{
			const ElementPtr block = chosenBy(written);
			std::string pacedBy;
			std::function<ElementPtr(const ElementPtr&)> walk = [&](const ElementPtr& element) -> ElementPtr
			{
				Children children;
				bool any = false;
				for (const ElementPtr& child : element->children)
				{
					const std::string name = child->name == "think" ? child->attribute("computer") : std::string();
					const auto found = name.empty() ? computers.end() : computers.find(name);
					if (found == computers.end() || !found->second.rules)
					{
						children.push_back(walk(child));
						any = any || children.back() != child;
						continue;
					}
					const std::string where = "<think computer=\"" + name + "\">";
					if (!child->attribute("object").empty() || !child->attribute("button").empty())
					{
						fail(where, "names a computer with <rules>, which press their own keys: no object= or button= here");
					}
					if (!pacedBy.empty() && computers[pacedBy].manner != found->second.manner)
					{
						fail(where, "a state's <computer> paces all its computers with <rules> alike, but '" + pacedBy + "' and '" + name + "' have different <manner>s");
					}
					if (pacedBy.empty()) { pacedBy = name; }
					children.insert(children.end(), found->second.rules->children.begin(), found->second.rules->children.end());
					any = true;
				}
				if (!any) { return element; }
				Made made = std::make_shared<Element>(*element);
				made->children = std::move(children);
				return ElementPtr(made);
			};
			for (const ElementPtr& child : block->children)
			{
				const auto found = child->name == "think" ? computers.find(child->attribute("computer")) : computers.end();
				if (child->name == "think" && found == computers.end())
				{
					fail("<computer> > <think computer=\"" + child->attribute("computer") + "\">", "names no computer of the <computers>");
				}
				if (child->name == "think" && found != computers.end() && found->second.searches && !found->second.rules)
				{
					fail("<computer> > <think computer=\"" + child->attribute("computer") + "\">", "straight in a state's <computer>, a <think> names a computer with <rules> or one that looks ahead in <seconds>; one that searches to a <depth> goes in a <condition>");
				}
			}
			const ElementPtr walked = walk(block);
			if (pacedBy.empty()) { return walked; }
			Made made = std::make_shared<Element>(*walked);
			setAttribute(*made, "computer", pacedBy);
			return ElementPtr(made);
		};

		std::function<ElementPtr(const ElementPtr&)> walk = [&](const ElementPtr& element) -> ElementPtr
		{
			Children children;
			bool any = false;
			for (const ElementPtr& child : element->children)
			{
				children.push_back(child->name == "computer" && element->name == "state" ? inState(child) : child->name == "computers" ? child : walk(child));
				any = any || children.back() != child;
			}
			if (!any) { return element; }
			Made made = std::make_shared<Element>(*element);
			made->children = std::move(children);
			return ElementPtr(made);
		};
		return walk(game);
	}

	ElementPtr withPictures(const ElementPtr& game)
	{
		std::map<std::string, ElementPtr> bitmaps;
		std::map<std::string, ElementPtr> drawings;
		std::map<std::string, ElementPtr> outlines;
		std::map<std::string, ElementPtr> animations;
		for (const ElementPtr& child : game->children)
		{
			if (child->name != "pictures") { continue; }
			for (const ElementPtr& picture : child->children)
			{
				if (picture->name == "animation")
				{
					const std::string name = picture->attribute("name");
					if (name.empty()) { fail("<pictures> > <animation>", "needs a name=, which an object's <animation from=\"...\" /> takes it by"); }
					if (!animations.emplace(name, picture).second) { fail("<pictures>", "two <animation>s are called '" + name + "'"); }
					continue;
				}
				if (picture->name == "drawing")
				{
					const std::string name = picture->attribute("name");
					if (name.empty()) { fail("<pictures> > <drawing>", "needs a name=, which a sprite's <drawing from=\"...\" /> takes it by"); }
					if (!drawings.emplace(name, picture).second) { fail("<pictures>", "two <drawing>s are called '" + name + "'"); }
					continue;
				}
				if (picture->name == "outline")
				{
					const std::string name = picture->attribute("name");
					if (name.empty()) { fail("<pictures> > <outline>", "needs a name=, which a sprite's <outline from=\"...\" /> takes it by"); }
					if (!outlines.emplace(name, picture).second) { fail("<pictures>", "two <outline>s are called '" + name + "'"); }
					continue;
				}
				if (picture->name != "bitmap") { continue; }
				const std::string name = picture->attribute("name");
				if (name.empty()) { fail("<pictures> > <bitmap>", "needs a name=, which a sprite's <bitmap from=\"...\" /> takes it by"); }
				if (!bitmaps.emplace(name, picture).second) { fail("<pictures>", "two <bitmap>s are called '" + name + "'"); }
			}
		}

		const auto taken = [&](const ElementPtr& over)
		{
			const std::string name = over->attribute("from");
			const auto found = bitmaps.find(name);
			if (found == bitmaps.end()) { fail("<bitmap from=\"" + name + "\">", "names no <bitmap> of the <pictures>"); }
			const ElementPtr& base = found->second;

			Made made = std::make_shared<Element>(*base);
			dropAttribute(*made, "name");
			for (const auto& [key, value] : over->attributes)
			{
				if (key != "from") { setAttribute(*made, key, value); }
			}
			const auto gives = [&](const std::string& tag) { return std::any_of(over->children.begin(), over->children.end(), [&](const ElementPtr& c) { return c->name == tag; }); };
			const auto sameColor = [](const ElementPtr& a, const ElementPtr& b) { return a->name == "color" && b->name == "color" && a->attribute("char") == b->attribute("char"); };

			// In the schema's order: rows, scale, colors, flip.
			Children children;
			for (const char* tag : { "row", "scale", "color", "flip" })
			{
				const std::string each = tag;
				if (each == "color")
				{
					for (const ElementPtr& c : base->children)
					{
						if (c->name != "color") { continue; }
						const auto mine = std::find_if(over->children.begin(), over->children.end(), [&](const ElementPtr& o) { return sameColor(o, c); });
						children.push_back(mine != over->children.end() ? *mine : c);
					}
					for (const ElementPtr& o : over->children)
					{
						if (o->name == "color" && std::none_of(base->children.begin(), base->children.end(), [&](const ElementPtr& c) { return sameColor(o, c); })) { children.push_back(o); }
					}
					continue;
				}
				const ElementPtr& from = gives(each) ? over : base;
				for (const ElementPtr& c : from->children)
				{
					if (c->name == each) { children.push_back(c); }
				}
			}
			made->children = std::move(children);
			return ElementPtr(made);
		};

		// <outline from="neon">: the pictures' outline of that name, its bands
		// all replaced by any this one gives, the rest one by one.
		const auto outlined = [&](const ElementPtr& over)
		{
			const std::string name = over->attribute("from");
			const auto found = outlines.find(name);
			if (found == outlines.end()) { fail("<outline from=\"" + name + "\">", "names no <outline> of the <pictures>"); }
			Made made = std::make_shared<Element>(*found->second);
			dropAttribute(*made, "name");
			if (const std::string into = over->attribute("class"); !into.empty()) { setAttribute(*made, "class", into); }
			made->line = over->line;

			const auto partOf = [](const ElementPtr& child) { return child->name == "gap" || child->name == "bitmap" ? std::string("band") : child->name; };
			Children children;
			for (const char* part : { "margin", "radius", "band", "alone", "end", "straight", "bend", "tee", "cross", "corner", "side", "middle" })
			{
				const auto isPart = [&](const ElementPtr& child) { return partOf(child) == part; };
				const ElementPtr& from = std::any_of(over->children.begin(), over->children.end(), isPart) ? over : found->second;
				std::copy_if(from->children.begin(), from->children.end(), std::back_inserter(children), isPart);
			}
			made->children = std::move(children);
			return ElementPtr(made);
		};

		std::function<ElementPtr(const ElementPtr&)> walk;

		// <animation from="wisp" />: the pictures' animation of that name in
		// its place, its frames' drawings and bitmaps taken in turn; a name=
		// of its own makes it a look.
		const auto animated = [&](const ElementPtr& over)
		{
			const std::string name = over->attribute("from");
			const auto found = animations.find(name);
			if (found == animations.end()) { fail("<animation from=\"" + name + "\">", "names no <animation> of the <pictures>"); }
			if (!over->children.empty()) { fail("<animation from=\"" + name + "\">", "takes the whole animation, so holds nothing of its own"); }
			Made made = std::make_shared<Element>(*found->second);
			dropAttribute(*made, "name");
			for (const auto& [key, value] : over->attributes)
			{
				if (key != "from") { setAttribute(*made, key, value); }
			}
			made->line = over->line;
			return walk(ElementPtr(made));
		};

		walk = [&](const ElementPtr& element) -> ElementPtr
		{
			if (element->name == "pictures") { return element; }
			if (element->name == "animation" && !element->attribute("from").empty()) { return animated(element); }
			if (element->name == "bitmap" && !element->attribute("from").empty()) { return taken(element); }
			if (element->name == "outline" && !element->attribute("from").empty()) { return walk(outlined(element)); }
			Children children;
			bool any = false;
			for (const ElementPtr& child : element->children)
			{
				// <drawing from="rock" />: the drawing's lines (or polygons) in its place
				if (child->name == "drawing" && !child->attribute("from").empty())
				{
					const std::string name = child->attribute("from");
					const auto found = drawings.find(name);
					if (found == drawings.end()) { fail("<drawing from=\"" + name + "\">", "names no <drawing> of the <pictures>"); }
					children.insert(children.end(), found->second->children.begin(), found->second->children.end());
					any = true;
					continue;
				}
				children.push_back(walk(child));
				any = any || children.back() != child;
			}
			if (!any) { return element; }
			Made made = std::make_shared<Element>(*element);
			made->children = std::move(children);
			return ElementPtr(made);
		};
		return walk(game);
	}

	ElementPtr changed(const ElementPtr& base, const ElementPtr& over, const std::string& where)
	{
		Made made = std::make_shared<Element>(*base);
		// A <tie>'s from= is one of the two it ties, not what it is taken from.
		const bool ties = base->name == "tie";
		if (!ties) { dropAttribute(*made, "from"); }
		// A group from= an object is a group, its members sharing what the object has.
		if (base->name == "object" && over->name == "group") { made->name = "group"; }
		for (const auto& [key, value] : over->attributes)
		{
			if (ties || key != "from") { setAttribute(*made, key, value); }
		}
		made->children = mergeChildren(base->name, base->children, over->children, where);
		return made;
	}

	std::set<std::string> namesIn(const ElementPtr& element)
	{
		std::set<std::string> names;
		if (const std::string name = element->attribute("name"); !name.empty()) { names.insert(name); }
		for (const ElementPtr& child : element->children)
		{
			if (child->name == "group" || child->name == "object" || child->name == "member" || child->name == "map")
			{
				const std::set<std::string> inner = namesIn(child);
				names.insert(inner.begin(), inner.end());
			}
		}
		return names;
	}

	std::set<std::string> spawnedIn(const ElementPtr& element, const Kit& kit)
	{
		std::set<std::string> names;
		std::set<std::pair<std::string, std::string>> taken;
		collect(element, kit, names, taken);
		return names;
	}

	void Kit::add(const ElementPtr& piece, const std::string& where)
	{
		const std::string name = piece->attribute("name");
		const std::string here = where + " > <" + piece->name + " name=\"" + name + "\">";
		if (piece->name != "object" && piece->name != "group" && piece->name != "map") { fail(where, "holds <object>s, <group>s and <map>s, not a <" + piece->name + ">"); }
		if (name.empty()) { fail(where, "has a <" + piece->name + "> with no name=\"...\""); }
		if (name.find('.') != std::string::npos) { fail(here, "a piece's name has no dots: they join the parts of a path"); }
		if (has(name)) { fail(here, "the top-level <objects> has another piece (or a member of one) called '" + name + "'"); }

		ElementPtr made = piece;
		if (const std::string from = piece->attribute("from"); !from.empty())
		{
			if (!isPiece(from)) { fail(here, "from=\"" + from + "\" names no piece of the top-level <objects> before it" + didYouMean(from, names())); }
			if (isMap(from) != (piece->name == "map")) { fail(here, "from=\"" + from + "\": a <map> is from= a <map>, and an object or a group from= an object or a group"); }
			made = take(from, piece, here);
		}

		std::vector<std::pair<std::string, std::string>> named;
		const auto walk = [&](const auto& self, const ElementPtr& group) -> void
		{
			for (const ElementPtr& child : group->children)
			{
				if (child->name == "member" && !child->attribute("name").empty())
				{
					const std::string member = child->attribute("name");
					if (has(member) || member == name || std::any_of(named.begin(), named.end(), [&](const auto& each) { return each.first == member; }))
					{
						fail(here, "has a member called '" + member + "', and the top-level <objects> has another piece or member of that name");
					}
					named.emplace_back(member, name);
				}
				else if (child->name == "group") { self(self, child); }
			}
		};
		if (made->name == "group" || made->name == "map") { walk(walk, made); }

		pieces[name] = made;
		order.push_back(name);
		for (const auto& [member, of] : named) { members[member] = of; }
	}

	bool Kit::has(const std::string& name) const
	{
		return pieces.count(name) > 0 || members.count(name) > 0;
	}

	bool Kit::isPiece(const std::string& name) const
	{
		return pieces.count(name) > 0;
	}

	bool Kit::isMap(const std::string& name) const
	{
		const auto piece = pieces.find(name);
		return piece != pieces.end() && piece->second->name == "map";
	}

	ElementPtr Kit::take(const std::string& name, const ElementPtr& over, const std::string& where) const
	{
		const std::string overName = over->attribute("name");
		if (const auto piece = pieces.find(name); piece != pieces.end())
		{
			return changed(piece->second, over, where);
		}
		const auto member = members.find(name);
		if (member == members.end()) { fail(where, "takes '" + name + "', which the top-level <objects> has no piece or member called" + didYouMean(name, names())); }
		const ElementPtr only = onlyMember(pieces.at(member->second), name);
		return changedMember(only, name, over, true, overName, where);
	}

	std::string Kit::pieceOf(const std::string& name) const
	{
		if (pieces.count(name)) { return name; }
		const auto member = members.find(name);
		return member == members.end() ? std::string{} : member->second;
	}

	std::vector<std::string> Kit::names() const
	{
		std::vector<std::string> all = order;
		for (const auto& [member, of] : members) { all.push_back(member); }
		return all;
	}

	void Kit::addSet(const std::string& tag, const std::string& name, const ElementPtr& set)
	{
		sets[{ tag, name }] = set;
	}

	ElementPtr Kit::setOf(const std::string& tag, const std::string& name) const
	{
		const auto found = sets.find({ tag, name });
		return found == sets.end() ? nullptr : found->second;
	}

	std::vector<ElementPtr> layOut(const XmlNode& objects, std::vector<ElementPtr> inherited, const Kit& kit, const std::string& where)
	{
		std::vector<ElementPtr> list = std::move(inherited);
		// The names written in this list: a second is a mistake, never a change
		// (changing is for what an outer list or a piece gave).
		std::set<std::string> writtenHere;
		for (std::unique_ptr<XmlNode> node = objects.getFirstChild(); node != nullptr; node = node->getNextSibling())
		{
			const ElementPtr written = elementOf(*node);
			const std::string tag = written->name;
			const std::string name = written->attribute("name");
			const std::string from = written->attribute("from");
			if (name.empty()) { fail(where, "has an <" + tag + "> with no name=\"...\""); }
			const std::string here = where + " > <" + tag + " name=\"" + name + "\">";
			if (name.find('.') != std::string::npos)
			{
				fail(here, "names '" + name + "', a numbered member of a group: change the whole group, or give the member a name= and change that");
			}

			const auto same = std::find_if(list.begin(), list.end(), [&](const ElementPtr& each) { return each->attribute("name") == name; });
			if (!from.empty())
			{
				if (!kit.has(from)) { fail(here, "from=\"" + from + "\" names no piece of the top-level <objects>" + didYouMean(from, kit.names())); }
				if (kit.isMap(from) != (tag == "map"))
				{
					fail(here, tag == "map" ? "from=\"" + from + "\" names a piece that is not a <map>; a <map> takes a <map> piece"
						: "from=\"" + from + "\" names a <map> piece, which only a <map> takes");
				}
				if (same != list.end()) { fail(here, "there is already an object or group called '" + name + "' here"); }
				writtenHere.insert(name);
				list.push_back(kit.take(from, written, here));
				continue;
			}
			if (!writtenHere.insert(name).second) { fail(here, "this <objects> already has an object, group or map called '" + name + "'"); }
			if (same != list.end())
			{
				*same = changed(*same, written, here);
				continue;
			}
			const auto holder = std::find_if(list.begin(), list.end(), [&](const ElementPtr& each) { return each->name == "group" && holdsMember(each, name); });
			if (holder != list.end())
			{
				*holder = changedMember(*holder, name, written, false, {}, here);
				continue;
			}
			const auto outer = std::find_if(list.begin(), list.end(), [&](const ElementPtr& each) { return each->name == "group" && holdsGroup(each, name); });
			if (outer != list.end() && tag == "group")
			{
				*outer = changedInner(*outer, name, written, here);
				continue;
			}
			// by its name: a map a map piece, anything else an object
			// or a group (or a member)
			if (kit.has(name) && kit.isMap(name) == (tag == "map"))
			{
				list.push_back(kit.take(name, written, here));
				continue;
			}
			list.push_back(written);
		}
		return list;
	}

	void addWaiting(std::vector<ElementPtr>& list, std::set<std::string> spawned, const std::set<std::string>& seen, const Kit& kit, const std::string& where)
	{
		std::set<std::string> placed = seen;
		for (const ElementPtr& element : list)
		{
			const std::set<std::string> names = namesIn(element);
			placed.insert(names.begin(), names.end());
			const std::set<std::string> more = spawnedIn(element, kit);
			spawned.insert(more.begin(), more.end());
		}

		while (!spawned.empty())
		{
			std::set<std::string> pieces;
			for (const std::string& name : spawned)
			{
				const std::string piece = kit.pieceOf(name);
				if (!piece.empty() && !placed.count(name) && !placed.count(piece)) { pieces.insert(piece); }
			}
			spawned.clear();
			for (const std::string& piece : pieces)
			{
				Made over = std::make_shared<Element>();
				over->name = "object";
				over->attributes.emplace_back("name", piece);
				Made waiting = std::make_shared<Element>(*kit.take(piece, over, where));
				waiting->children.erase(std::remove_if(waiting->children.begin(), waiting->children.end(),
					[](const ElementPtr& child) { return child->name == "exists"; }), waiting->children.end());
				Made exists = std::make_shared<Element>();
				exists->name = "exists";
				exists->text = "false";
				waiting->children.push_back(exists);
				list.push_back(waiting);

				const std::set<std::string> names = namesIn(waiting);
				placed.insert(names.begin(), names.end());
				const std::set<std::string> more = spawnedIn(waiting, kit);
				spawned.insert(more.begin(), more.end());
			}
		}
	}
}
