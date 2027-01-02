// window.h
// XML Game Engine
// author: beefviper
// date: Sept 28, 2026

#pragma once

#include "picture/bitmap.h"
#include "engine/keys.h"
#include "engine/resources.h"
#include "game/object.h"
#include "picture/color.h"
#include "play/light.h"
#include "play/particles.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

namespace xge
{
	class LaidPictures;

	// A window, in the engine's terms only. The contract, in full in
	// docs/reference/engine.md "What a window must do". A window must:
	//   1. open at the game's size times its scale, or throw runtime_error;
	//   2. keep the game's proportions when resized (fit, centre, bars);
	//   3. make the texture of a picture it is told of (ready()), before
	//      the game starts and as new ones come; sizes are the game's own
	//      (Object::pictureSize), never the window's;
	//   4. keep one texture a picture, by its id (Textures), however many
	//      objects show it, made again only when that picture is drawn anew
	//      (PictureId::version);
	//   5. show() each picture it is given, between clear() and display():
	//      where and as large as it says, turned about its middle, flipped,
	//      its colours times the tint, smoothed or with hard edges, laid
	//      over what is there or multiplying it;
	//   6. report keys that changed (pollEvents()) and close when asked;
	//   7. report the mouse, in the game's pixels, and the pads (controls());
	//   8. say how many of its pixels go to one of the game's now (fit()),
	//      and start pictureScale() at that when it opens.
	// It may assume positions and sizes are the game's own pixels, a picture
	// changes only with visualDirty or pictureScale(), a bitmap is straight
	// (not premultiplied) RGBA from the top left, and every call comes from
	// one thread. It changes nothing on an object but visualDirty.
	class Window
	{
	public:
		// One picture as the graphics card is to show it. The game's own
		// pixels: where its top left is before it is turned, and how large.
		struct Shown
		{
			PictureId picture;
			Vector2f position;
			Vector2f size;
			float degrees{ 0.0f };      // clockwise, about its middle
			bool flipped{ false };      // left to right
			bool smooth{ false };
			Color tint{ 255, 255, 255, 255 };   // its alpha: how much of it is there
			bool multiplies{ false };   // what is there is multiplied by it, not covered
			Name of;                    // who shows it
			std::uint32_t number{ 0 };  // above 0: which of the many of that one
		};

		// Where its corners come: top left, top right, bottom left and bottom
		// right of the picture as it was drawn, so a flip is the left ones
		// changed for the right.
		static std::array<Vector2f, 4> cornersOf(const Shown& shown) noexcept;

		virtual ~Window() = default;

		virtual bool isOpen() const = 0;
		virtual void close() = 0;

		// Where the window is on the screen, so that the next one can open in
		// the same place. A window that is not a window of its own keeps the
		// defaults.
		virtual std::pair<int, int> position() const { return { 0, 0 }; }
		virtual void setPosition(int x, int y) { (void)x; (void)y; }

		// The text on the window's title bar, which a front end can keep up
		// to date (the game's name, whether it is playing, how fast). A
		// window that is not a window of its own has no title bar and ignores
		// it.
		virtual void setTitle(const std::string& title) { (void)title; }

		// <fullscreen />: the window fills the screen, the game fitted in it,
		// or goes back to the window it was. A window that is not a window
		// of its own ignores it.
		virtual void toggleFullscreen() {}

		// Called once, right after the window is created (see Engine's
		// constructor): makes every object's picture (rule 3 above) and clears
		// Object::Drawn::visualDirty. Positions and sizes are already final: the
		// game works them out when it loads.
		virtual void init(std::vector<Object>& objects) { for (Object& object : objects) { prepare(object); } }

		// Every key that changed since the last call. A close request closes
		// the window; callers check isOpen().
		virtual std::vector<KeyChange> pollEvents() = 0;

		// What the mouse and the gamepads are doing now, asked for once a
		// frame after pollEvents (Engine::handleControls makes presses of
		// what changed). A window with neither says nothing is there.
		virtual Controls controls() { return {}; }

		// colorName matches a sprite's color argument (e.g. "black") -
		// see WindowDesc::background and xge::colorFromName (picture/color.h).
		virtual void clear(const std::string& colorName) = 0;

		// Makes an object's picture again if its visualDirty flag is set (a
		// text's number changed, a new look) and clears the flag. draw()
		// calls it first.
		virtual void prepare(Object& object);

		// Shows what the object is made of (shownOf), a picture at a time.
		virtual void draw(Object& object);

		// Lays the dark over what has been drawn since clear(): a picture
		// that multiplies it. `layer` tells two in one frame apart; the
		// picture is made again only when the night is another.
		// Every particle of a cloud, over what has been drawn. `placed` says where
		// on the screen a place of the game is.
		void drawParticles(const Particles::Cloud& cloud, const std::function<Vector2f(Vector2f)>& placed);
		virtual void darken(const Night& night, Vector2f size, std::size_t layer);

		virtual void display() = 0;

		// What has been drawn since clear(), asked for before display(): the
		// window's own pixels, straight RGBA from the top left (alpha not
		// meaningful). Empty from a window that cannot read its pixels back.
		// For tests that look at what a library really shows.
		virtual Bitmap capture() { return {}; }

		// How many of the window's pixels show one of the game's now: the
		// game's <scale>, or what fits after a resize. 1 for a window that
		// is not one of its own.
		virtual float fit() const { return 1.0f; }

		// The scale the pictures are drawn at (Window::pictureOf). The
		// engine sets it to fit() once a resize has settled (SettledFit), so
		// text and shapes are drawn again, sharp, at the window's size.
		float pictureScale() const noexcept { return drawnScale; }
		void setPictureScale(float scale) noexcept { drawnScale = scale > 0.0f ? scale : 1.0f; }

		// The game's pictures, which the window shows and draws its texts
		// and shapes into (the Engine gives them); until then its own.
		void usePictures(Resources& resources) noexcept { gamePictures = &resources; }

		// The object as one finished picture, turned and flipped by the
		// engine: what it draws itself is made of these. Its own bitmap or
		// image, or its circle, rectangle or text drawn at pictureScale(). A
		// circle or rectangle is shared by every object of that size and
		// colour; a text is the object's own picture, drawn again when its
		// words or the scale change.
		PictureId pictureOf(const Object& object);

		// How much of it is seen: 0 none, 255 all.
		static std::uint8_t opacityOf(const Object& object) noexcept { return static_cast<std::uint8_t>(std::lround(std::clamp(object.opacity, 0.0f, 1.0f) * 255.0f)); }

		// The object as a graphics card is to show it: its picture as it was
		// drawn, and how to turn and flip it. A turning drawing of lines is
		// a bar for each line, with round ends if it is thick, so it stays
		// sharp at any size. Good until the next call.
		const std::vector<Shown>& shownOf(Object& object);

		// Its pictures laid on a map's ground under a <view>.
		LaidPictures& laid();

		// How many textures the window has made since it opened: one a
		// picture, and again for a picture drawn anew.
		std::size_t texturesMade() const noexcept { return madeTextures; }

	protected:
		// The picture's texture is made, if it is not yet.
		virtual void ready(const Shown& shown) { (void)shown; }
		virtual void show(const Shown& shown) { ready(shown); }

		// A window that places pictures on the game's whole pixels, so none
		// is sampled between two of its own; false for one that moves them
		// by parts of a pixel.
		virtual bool onWholePixels() const noexcept { return true; }

		// One more texture made, for a window that counts without Textures.
		void madeTexture() noexcept { ++madeTextures; }

		// The textures a window keeps, one a picture by its id. `make(bitmap,
		// texture)` makes `texture` (as it was: none yet, or the picture's
		// older pixels) from the picture's pixels, the first time and when it
		// has been drawn anew.
		template <typename Texture>
		class Textures
		{
		public:
			explicit Textures(Window& window) noexcept : owner(window) {}

			template <typename Make>
			Texture& of(PictureId picture, Make&& make)
			{
				letGo(make);
				Held& held = kept[picture.index()];
				if (!held.made || held.version != picture.version())
				{
					static const Bitmap none;
					make(picture.get() ? *picture : none, held.texture);
					held.made = true;
					held.version = picture.version();
					++owner.madeTextures;
				}
				return held.texture;
			}

			// Each texture, to let go of with the library's own call.
			template <typename Each>
			void forEach(Each&& each)
			{
				for (auto& [index, held] : kept) { (void)index; each(held.texture); }
			}
			void clear() { kept.clear(); }

		private:
			// Those whose pictures the game has let go of: made of nothing,
			// which takes the least a library can.
			template <typename Make>
			void letGo(Make&& make)
			{
				const std::size_t gone = owner.gamePictures->letGo();
				if (gone == seenGone) { return; }
				seenGone = gone;
				static const Bitmap none;
				for (auto& [index, held] : kept)
				{
					if (!held.made || !owner.gamePictures->isLetGo(index)) { continue; }
					make(none, held.texture);
					held.made = false;
				}
			}

			struct Held
			{
				Texture texture{};
				std::uint32_t version{};
				bool made{ false };
			};
			Window& owner;
			std::unordered_map<std::uint32_t, Held> kept;
			std::size_t seenGone{};
		};

	private:
		PictureId pictureNow(const Object& object);
		// The same, all of it, for one that is <filled>.
		PictureId wholePicture(const Object& object);
		void showLines(const Turnable& drawing, const Shown& square);

		// What each object showed when it was last made ready, and the
		// pictureScale it was drawn at.
		struct Ready
		{
			PictureId picture;
			float drawnAt{ 0.0f };
		};
		std::unordered_map<Name, Ready> readied;   // by object name
		std::vector<Shown> showing;             // shownOf's

		// What the bars of lines are made of: a white pixel, and a white
		// round of each thickness at the scale they were drawn at.
		PictureId dot;
		struct Round
		{
			PictureId picture;
			float drawnAt{ 0.0f };
		};
		std::unordered_map<int, Round> rounds;

		// The dark of each layer, as last laid.
		struct Laid
		{
			Night night;
			Vector2f size;
			PictureId picture;
		};
		std::vector<Laid> nights;
		std::uint32_t dotsShown{ 0 };   // since the picture was begun

		float drawnScale{ 1.0f };
		Resources ownPictures;
		std::shared_ptr<LaidPictures> laidPictures;
		Resources* gamePictures{ &ownPictures };
		std::size_t madeTextures{};
		// Each text's own picture, by its object, with what it was drawn
		// from.
		struct DrawnFrom
		{
			PictureId picture;
			std::string drawnFrom;
		};
		std::unordered_map<std::uint32_t, DrawnFrom> texts;
		// Each bar's, the same way.
		std::unordered_map<std::uint32_t, DrawnFrom> bars;
	};

	// When a window's pictures are drawn again at its size: once its fit()
	// has held still a quarter of a second, so a window being dragged
	// stretches what it has and redraws once, when it is let go.
	class SettledFit
	{
	public:
		static constexpr double kSettle = 0.25;   // seconds

		explicit SettledFit(float start = 1.0f) noexcept : drawn(start), seen(start) {}

		// The fit now, at `seconds` on any steady clock. Gives the scale to
		// draw at, once, when it has settled at a new one; nothing otherwise.
		std::optional<float> update(float fit, double seconds) noexcept
		{
			if (fit != seen)
			{
				seen = fit;
				since = seconds;
				return std::nullopt;
			}
			if (seen == drawn || seconds - since < kSettle) { return std::nullopt; }
			drawn = seen;
			return drawn;
		}

	private:
		float drawn;
		float seen;
		double since{ 0.0 };
	};

	// Draws one object, unless it is <dark> and unlit or blinked out, raised
	// off the ground by its <altitude> (its own position stays on the ground),
	// and what is beneath it first.
	inline void drawObject(Window& window, Object& object)
	{
		if (object.dark.hidden) { return; }
		if (object.drawn.beneath) { window.draw(*object.drawn.beneath); }
		if (object.blinkedOut()) { return; }
		if (object.altitude == 0.0f)
		{
			window.draw(object);
			return;
		}
		const float ground = object.position.y;
		object.position.y = ground - object.altitude;
		window.draw(object);
		object.position.y = ground;
	}

	// The objects `which` says, in the order they are drawn: as listed, a
	// copy right after the piece it was spawned from when that piece is in
	// the list (so a copy is drawn where its piece is written, under what
	// is written after it), and those with a drawOrder (cards, a hand)
	// last, lowest first.
	template <typename Which>
	const std::vector<Object*>& drawingOrder(std::vector<Object>& objects, Which which)
	{
		static std::vector<Object*> order;
		static std::vector<Object*> later;
		// Kept from picture to picture; a piece is in this list when its
		// `seen` is this picture's.
		struct Copies
		{
			std::size_t seen{};
			std::vector<Object*> copies;
		};
		static std::unordered_map<const std::string*, Copies> copiesOf;
		static std::size_t picture = 0;
		++picture;
		order.clear();
		later.clear();
		for (auto& object : objects)
		{
			if (!object.copyOf.empty()) { continue; }
			Copies& piece = copiesOf[&object.name.str()];
			piece.seen = picture;
			piece.copies.clear();
		}
		const auto pieceOf = [&](const Object& object) -> Copies*
		{
			if (object.copyOf.empty()) { return nullptr; }
			const auto found = copiesOf.find(&object.copyOf.str());
			return found != copiesOf.end() && found->second.seen == picture ? &found->second : nullptr;
		};
		for (auto& object : objects)
		{
			Copies* piece = pieceOf(object);
			if (piece && which(object)) { piece->copies.push_back(&object); }
		}
		const auto place = [&](Object& object)
		{
			if (object.drawOrder != 0) { later.push_back(&object); }
			else { order.push_back(&object); }
		};
		for (auto& object : objects)
		{
			if (pieceOf(object)) { continue; }
			if (which(object)) { place(object); }
			if (!object.copyOf.empty()) { continue; }
			for (Object* copy : copiesOf[&object.name.str()].copies) { place(*copy); }
		}
		std::stable_sort(later.begin(), later.end(), [](const Object* a, const Object* b) { return a->drawOrder < b->drawOrder; });
		order.insert(order.end(), later.begin(), later.end());
		return order;
	}

	// The objects `which` says, in drawingOrder.
	template <typename Which>
	void drawInOrder(Window& window, std::vector<Object>& objects, Which which)
	{
		for (Object* object : drawingOrder(objects, which)) { drawObject(window, *object); }
	}

	enum class WindowBackend
	{
		SFML3,
		Raylib,
		SDL2,
		OpenGL,
		Vulkan,
		Direct3D9,    // Windows only
		Direct3D10,   // Windows only
		Direct3D11,   // Windows only
		Direct3D12,   // Windows only
		None   // a window never opened (window/null.h): always built, never the default
	};

	// The one place that knows every backend. A program is built with some
	// (options.cmake: SFML 3 alone by default, all for the tests);
	// WindowBackend names them all, so a name in a settings file still means
	// something, and available() says which can be made.
	class WindowFactory
	{
	public:
		// Throws std::runtime_error if the library cannot start, or was not built
		// into this program (the message says which are).
		static std::unique_ptr<Window> create(const WindowDesc& windowDesc, WindowBackend backend = defaultBackend());

		// Whether this program was built with the backend.
		static bool available(WindowBackend backend);

		// The backends this program was built with, in WindowBackend's order.
		static std::vector<WindowBackend> availableBackends();

		// SFML 3 when it is built, otherwise the first one that is; None only
		// when none is.
		static WindowBackend defaultBackend();

		// The backend's plain lower case name, as -w takes it: "sfml3", "raylib",
		// "sdl2", "opengl", "vulkan", "direct3d9", "direct3d10", "direct3d11", "direct3d12", "none".
		static std::string name(WindowBackend backend);
	};
}
