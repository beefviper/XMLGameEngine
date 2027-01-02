<?xml version="1.0" encoding="UTF-8"?>
<!-- sounds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's <sounds>, notes played on the browser's oscillators, and <play>. A
     sound played again starts again, and one that follows is heard from where
     across the window the thing that played it is. One that loops goes round until
     it is silenced or the game starts over, or as a state's <music> while that
     state is the one played. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="files">

  <xsl:template match="game/sounds | sounds/sound | sound/@name | sound/@wave | sound/volume | sound/note | note/@pitch | note/@to | note/@wave | sound/rest
      | sound/pan | pan/follow | sound/loop | sound/part | part/@wave | part/note | part/rest
      | sound/attack | sound/decay | sound/sustain | sound/release | sound/curved | part/attack | part/decay | part/sustain | part/release | part/curved" mode="knows" />
  <xsl:template match="collision/play | animation/frame/play | action/play | input/play | condition/play | timer/play | then/play | play/@sound | otherwise/play | full/play | checks/line/play | checks/connects/play" mode="knows">
    <!-- by a key it goes round only while that is held -->
    <xsl:if test="$sounds[@name = current()/@sound]/loop and (parent::input or parent::action/@name = //input/trigger/@action and parent::action[*[not(self::turn or self::thrust or self::play[@sound = $sounds[loop]/@name])]])">of a sound that goes round while a key is held</xsl:if>
  </xsl:template>
  <xsl:template match="collision/silence | action/silence | input/silence | condition/silence | timer/silence | then/silence | silence/@sound | otherwise/silence" mode="knows" />
  <xsl:template match="state/music | music/@sound" mode="knows" />
  <xsl:template match="state[1]/music[not(@sound = //sounds/sound[loop]/@name)]" mode="knows" priority="2">of the first state, played once</xsl:template>

  <!-- a recording: a file of its own in the page, played as it is -->
  <xsl:template match="sound/path" mode="knows">
    <xsl:if test="../loop or ../pan or ../@name = //silence/@sound or ../@name = //music/@sound">of a sound that goes round, is panned or is silenced</xsl:if>
  </xsl:template>
  <xsl:variable name="recordings" select="/game/sounds/sound[path]" />
  <xsl:template match="sound/path" mode="file-name">
    <xsl:param name="path" select="normalize-space(.)" />
    <xsl:choose>
      <xsl:when test="contains($path, '/')"><xsl:apply-templates select="." mode="file-name"><xsl:with-param name="path" select="substring-after($path, '/')" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:value-of select="$path" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="recordings">
    <xsl:if test="$recordings">
      <xsl:text>
&lt;!-- The recordings. --&gt;
</xsl:text>
      <xsl:for-each select="$recordings/path[not(normalize-space(.) = preceding::path)]">
        <xsl:variable name="name"><xsl:apply-templates select="." mode="file-name" /></xsl:variable>
        <xsl:value-of select="concat('&lt;audio id=&quot;', $name, '&quot; src=&quot;data:audio/')" />
        <xsl:choose>
          <xsl:when test="substring-after($name, '.') = 'mp3'">mpeg</xsl:when>
          <xsl:otherwise><xsl:value-of select="substring-after($name, '.')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(';base64,', files:base64(normalize-space(.)), '&quot;&gt;&lt;/audio&gt;&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <xsl:variable name="hisses" select="boolean($sounds//@wave[. = 'noise'])" />
  <xsl:variable name="music" select="$states/music" />
  <xsl:variable name="loops" select="$sounds[loop][@name = //play/@sound or @name = $music/@sound]" />
  <xsl:variable name="played-loops" select="$loops[@name = //play[count(. | $hummed) != count($hummed)]/@sound]" />
  <xsl:variable name="shaped" select="$sounds//*[self::attack or self::decay or self::release]" />

  <xsl:template match="play" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat(&quot;playSound('&quot;, @sound, &quot;'&quot;)" />
    <xsl:if test="$it != '' and $sounds[@name = current()/@sound]/pan/follow"><xsl:value-of select="concat(', ', $it)" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="silence" mode="do"><xsl:value-of select="concat(&quot;silence('&quot;, @sound, &quot;');&quot;)" /></xsl:template>

  <!-- notes: [{ pitch: 440, wave: 'sine', seconds: 0.1 }, ...] of a sound or a part -->
  <xsl:template match="sound | part" mode="notes">
    <xsl:variable name="its" select="." />
    <!-- how loud along each note: its own, else its sound's -->
    <xsl:for-each select="attack | decay | sustain | release | curved | ../self::sound/*[self::attack or self::decay or self::sustain or self::release or self::curved][not($its/*[name() = name(current())])]">
      <xsl:value-of select="concat(' ', name(), ': ')" />
      <xsl:choose><xsl:when test="self::curved">true</xsl:when><xsl:otherwise><xsl:value-of select="number(.)" /></xsl:otherwise></xsl:choose>
      <xsl:text>,</xsl:text>
    </xsl:for-each>
    <xsl:text> notes: [</xsl:text>
    <xsl:for-each select="note | rest">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>{ </xsl:text>
      <xsl:if test="self::note">
        <xsl:text>pitch: </xsl:text><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="@pitch" /></xsl:call-template><xsl:text>, </xsl:text>
        <xsl:if test="@to"><xsl:text>to: </xsl:text><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="@to" /></xsl:call-template><xsl:text>, </xsl:text></xsl:if>
        <xsl:variable name="wave" select="ancestor-or-self::*[@wave][1]/@wave" />
        <xsl:if test="$wave and $wave != 'square'"><xsl:value-of select="concat(&quot;wave: '&quot;, $wave, &quot;', &quot;)" /></xsl:if>
      </xsl:if>
      <xsl:value-of select="concat('seconds: ', number(.), ' }')" />
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template name="sounds">
    <xsl:if test="$sounds and (//play or $music or $let-out/@sound)">
      <xsl:text>
// The sounds: the notes of each, how high (in hertz), what they slide to and
// how many seconds long</xsl:text>
      <xsl:if test="$sounds/part">; some have parts that play at once</xsl:if>
      <xsl:if test="$recordings">.
// Some are recordings</xsl:if>
      <xsl:text>.
const sounds = {
</xsl:text>
      <xsl:for-each select="$sounds">
        <xsl:value-of select="concat(&quot;  '&quot;, @name, &quot;': {&quot;)" />
        <xsl:if test="loop"> loop: true,</xsl:if>
        <xsl:if test="volume"><xsl:value-of select="concat(' volume: ', number(volume), ',')" /></xsl:if>
        <xsl:if test="pan/follow"> follows: true,</xsl:if>
        <xsl:if test="pan[not(*)]"><xsl:value-of select="concat(' pan: ', number(pan), ',')" /></xsl:if>
        <xsl:choose>
          <xsl:when test="part">
            <xsl:text> parts: [&#10;</xsl:text>
            <xsl:for-each select="part"><xsl:text>    {</xsl:text><xsl:apply-templates select="." mode="notes" /><xsl:text> },&#10;</xsl:text></xsl:for-each>
            <xsl:text>  ]</xsl:text>
          </xsl:when>
          <xsl:when test="path"> recording: '<xsl:apply-templates select="path" mode="file-name" />'</xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="notes" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};

// A browser lets a page be heard only once a key has been pressed.
let speakers;
addEventListener('keydown', () => { speakers ??= new AudioContext(); });
</xsl:text>
      <xsl:if test="$played-loops">
        <xsl:text>
// The sounds that go round and round now.
const looping = new Set();
</xsl:text>
      </xsl:if>
      <xsl:if test="$hummed"><xsl:text>
// The sounds that go round while a key is down: those of this frame.
const humming = new Set();
</xsl:text></xsl:if>
      <xsl:text>
// Plays a sound from its start</xsl:text><xsl:if test="$played-loops">, or round and round from the next frame on</xsl:if><xsl:text>.
function playSound(name</xsl:text><xsl:if test="$sounds/pan/follow">, thing</xsl:if><xsl:text>) {
</xsl:text>
      <xsl:if test="$played-loops"><xsl:text>  if (sounds[name].loop) {
    looping.add(name);
    return;
  }
</xsl:text></xsl:if>
      <xsl:text>  if (!speakers) return;
  const sound = sounds[name];
</xsl:text>
      <!-- a block of things all play it as they step -->
      <xsl:if test="$marching/frame/play"><xsl:text>  if (sound.began === speakers.currentTime) return; // for another of them, just now
  sound.began = speakers.currentTime;
</xsl:text></xsl:if>
      <xsl:if test="$sounds/pan/follow"><xsl:text>  if (sound.follows) sound.thing = thing;&#10;</xsl:text></xsl:if>
      <xsl:if test="$recordings"><xsl:text>  if (sound.recording) {
    const recording = document.getElementById(sound.recording);
    recording.volume = sound.volume</xsl:text><xsl:if test="$recordings[not(volume)]"> ?? 0.3</xsl:if><xsl:text>;
    recording.currentTime = 0;
    recording.play();
    return;
  }
</xsl:text></xsl:if>
      <xsl:text>  stopNotes(sound);
  playNotes(sound, speakers.currentTime);
}

function stopNotes(sound) {
  sound.tones?.forEach(tone => tone.stop());
  sound.tones = [];
}
</xsl:text>
      <xsl:if test="//silence">
        <xsl:text>
function silence(name) {
  </xsl:text><xsl:if test="$played-loops">looping.delete(name);
  </xsl:if><xsl:text>stopNotes(sounds[name]);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$loops">
        <xsl:text>
// Each time round is ready a little before the last one ends, so that there is no
// gap. What is not to be heard any more stops.
function loopSounds() {
  if (!speakers) return;
  const { currentTime } = speakers;
</xsl:text>
        <xsl:if test="$music">
          <xsl:choose>
            <xsl:when test="$staged"><xsl:text>  const { music } = current();&#10;</xsl:text></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat(&quot;  const music = '&quot;, $music/@sound, &quot;';&#10;&quot;)" /></xsl:otherwise>
          </xsl:choose>
        </xsl:if>
        <xsl:text>  for (const [name, sound] of Object.entries(sounds)) {
    if (!sound.loop) continue;
    if (</xsl:text>
        <xsl:if test="$played-loops">!looping.has(name)</xsl:if>
        <xsl:if test="$played-loops and $hummed"> &amp;&amp; </xsl:if>
        <xsl:if test="$hummed">!humming.has(name)</xsl:if>
        <xsl:if test="($played-loops or $hummed) and $music"> &amp;&amp; </xsl:if>
        <xsl:if test="$music">name !== music</xsl:if>
        <xsl:text>) {
      stopNotes(sound);
      sound.ends = 0;
    } else if (!(sound.ends &gt; currentTime + 0.1)) {
      sound.ends = playNotes(sound, Math.max(sound.ends ?? 0, currentTime));
    }
  }
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// Plays the notes of a sound one after the other from a time on</xsl:text>
      <xsl:choose>
        <xsl:when test="$shaped">, each as loud
// along its length as loudnessAlong says</xsl:when>
        <xsl:otherwise>, each rising
// and falling over two thousandths of a second so that it does not click</xsl:otherwise>
      </xsl:choose>
      <xsl:text>.
function playNotes(sound, start) {
  sound.panner ??= speakers.createStereoPanner();
  sound.panner.connect(speakers.destination);
  sound.panner.pan.value = sound.pan ?? 0;
</xsl:text>
      <xsl:if test="$loops"><xsl:text>  sound.tones = (sound.tones ?? []).filter(tone =&gt; tone.ends &gt; speakers.currentTime);&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$sounds/part">
          <xsl:if test="$loops"><xsl:text>  let ends = start;&#10;</xsl:text></xsl:if>
          <xsl:text>  for (const part of sound.parts ?? [sound]) {&#10;    let at = start;&#10;</xsl:text>
          <xsl:call-template name="play-notes"><xsl:with-param name="notes" select="'part.notes'" /><xsl:with-param name="shape" select="'part'" /><xsl:with-param name="indent" select="'    '" /></xsl:call-template>
          <xsl:if test="$loops"><xsl:text>    ends = Math.max(ends, at);&#10;</xsl:text></xsl:if>
          <xsl:text>  }&#10;</xsl:text>
          <xsl:if test="$loops"><xsl:text>  return ends;&#10;</xsl:text></xsl:if>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>  let at = start;&#10;</xsl:text>
          <xsl:call-template name="play-notes"><xsl:with-param name="notes" select="'sound.notes'" /><xsl:with-param name="shape" select="'sound'" /><xsl:with-param name="indent" select="'  '" /></xsl:call-template>
          <xsl:if test="$loops"><xsl:text>  return at;&#10;</xsl:text></xsl:if>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>}&#10;</xsl:text>
      <xsl:if test="$shaped">
        <xsl:text>
// How loud a note is every two thousandths of a second: up in its first `attack`
// seconds, down to `sustain` in the next `decay`, and to nothing in the last
// `release`. A `curved` one falls quickly at first, as a bell does.
function loudnessAlong(seconds, volume, { attack = 0.002, decay = 0, sustain = 0, release = 0.002, curved }) {
  const fall = (from, to, done) => {
    const left = Math.max(0, 1 - done);
    return to + (from - to) * (curved ? left ** 3 : left);
  };
  const held = at => {
    if (at &lt; attack) return at / attack;
    return decay ? fall(1, sustain, (at - attack) / decay) : 1;
  };
  const letGo = Math.max(0, seconds - release);
  const count = Math.ceil(seconds * 500) + 1;
  return Float32Array.from({ length: count }, (_, index) => {
    const at = index / (count - 1) * seconds;
    return volume * (at &gt; letGo ? fall(held(letGo), 0, (at - letGo) / release) : held(at));
  });
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$hisses">
        <xsl:text>
// Noise: a height drawn at random twice in each wave, so that a high one hisses
// and a low one rumbles.
function hiss(pitch, to, seconds) {
  const rate = speakers.sampleRate;
  const buffer = speakers.createBuffer(1, Math.ceil(seconds * rate), rate);
  const samples = buffer.getChannelData(0);
  let height = 0;
  let along = 1;
  for (let i = 0; i &lt; samples.length; ++i) {
    if (along >= 1) {
      along -= 1;
      height = Math.random() * 2 - 1;
    }
    samples[i] = height;
    along += 2 * pitch * (to / pitch) ** (i / samples.length) / rate;
  }
  const noise = speakers.createBufferSource();
  noise.buffer = buffer;
  return noise;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$made"><xsl:call-template name="made-waves" /></xsl:if>
      <xsl:if test="$sounds/pan/follow">
        <xsl:text>
// A sound that follows is heard where the thing that played it is now.
function panSounds() {
  for (const { panner, thing } of Object.values(sounds)) {
    if (!thing) continue;
    const across = (thing.x + thing.width / 2) / windowWidth * 2 - 1;
    panner.pan.value = Math.max(-1, Math.min(1, across));
  }
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- the waves of the game's own, and how each of their ways makes a sample -->
  <xsl:template name="made-waves">
    <xsl:text>
// The waves of the game's own: each begins a note, and then says at every sample
// how far out it is at the pitch it has now.
const waves = {
</xsl:text>
    <xsl:for-each select="$made">
      <xsl:value-of select="concat(&quot;  '&quot;, @name, &quot;': &quot;)" />
      <xsl:choose>
        <xsl:when test="@method = 'bent'">
          <xsl:text>() =&gt; bent(</xsl:text><xsl:apply-templates select="by" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="depth" mode="value" />
          <xsl:if test="fade"><xsl:text>, </xsl:text><xsl:apply-templates select="fade" mode="value" /></xsl:if>
        </xsl:when>
        <xsl:when test="@method = 'drawn'">() =&gt; drawn([<xsl:apply-templates select="." mode="heights" />]</xsl:when>
        <xsl:when test="@method = 'register'">() =&gt; rattled(<xsl:value-of select="number(bits)" />, [<xsl:apply-templates select="." mode="taps" />]</xsl:when>
        <xsl:otherwise>pitch =&gt; plucked(<xsl:apply-templates select="ring" mode="value" />, pitch</xsl:otherwise>
      </xsl:choose>
      <xsl:text>),&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>};

// A note of one of them, made before it is played.
function recorded(next, pitch, to, seconds) {
  const rate = speakers.sampleRate;
  const buffer = speakers.createBuffer(1, Math.ceil(seconds * rate), rate);
  const samples = buffer.getChannelData(0);
  for (let i = 0; i &lt; samples.length; ++i) samples[i] = next(pitch * (to / pitch) ** (i / samples.length));
  const note = speakers.createBufferSource();
  note.buffer = buffer;
  return note;
}
</xsl:text>
    <xsl:if test="$made/@method = 'bent'">
      <xsl:text>
// A sine that another, `by` times as fast, pushes back and forth, less and less
// until `fade` seconds have gone.
function bent(by, depth, fade = Infinity) {
  let turn = 0;
  let otherTurn = 0;
  let seconds = 0;
  return pitch =&gt; {
    const push = depth * Math.max(0, 1 - seconds / fade) ** 2;
    const height = Math.sin(2 * Math.PI * turn + push * Math.sin(2 * Math.PI * otherTurn));
    turn = (turn + pitch / speakers.sampleRate) % 1;
    otherTurn = (otherTurn + pitch * by / speakers.sampleRate) % 1;
    seconds += 1 / speakers.sampleRate;
    return height;
  };
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'drawn'">
      <xsl:text>
// One turn of the wave as its heights, round and round.
function drawn(heights) {
  let turn = 0;
  return pitch =&gt; {
    const height = heights[Math.floor(turn * heights.length)];
    turn = (turn + pitch / speakers.sampleRate) % 1;
    return height;
  };
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'register' or $made/@method = 'plucked'">
      <xsl:text>
// A shift register moved on by one: its taps, counted from 1, make the bit that
// goes in at the top as the lowest falls out.
function movedOn(register, bits, taps) {
  const odd = taps.filter(tap =&gt; register &gt;&gt; (tap - 1) &amp; 1).length % 2;
  return register &gt;&gt; 1 | odd &lt;&lt; (bits - 1);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'register'">
      <xsl:text>
// Up or down as the lowest bit of a register is 1 or 0, which moves on twice a turn.
function rattled(bits, taps) {
  let register = 1;
  let turn = 0;
  return pitch =&gt; {
    const height = register &amp; 1 ? 1 : -1;
    for (turn += 2 * pitch / speakers.sampleRate; turn &gt;= 1; --turn) register = movedOn(register, bits, taps);
    return height;
  };
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'plucked'">
      <xsl:text>
// A string: a burst of noise in a loop one turn long, each sample averaged with the
// one before as it comes round, so that it softens, and dies away in `ring` seconds.
// The averaging takes half a sample, and the loop ends between two.
function plucked(ring, pitch) {
  const length = speakers.sampleRate / pitch - 0.5;
  const between = length % 1;
  const kept = 0.001 ** (1 / (pitch * ring));
  const string = [];
  for (let noise = 0x4d2b; string.length &lt;= Math.floor(length); noise = movedOn(noise, 15, [1, 2])) string.push(noise &amp; 1 ? 1 : -1);
  const middle = string.reduce((sum, height) =&gt; sum + height) / string.length;
  string.forEach((height, at) =&gt; { string[at] = height - middle; });
  let at = 0;
  let before = 0;
  return () =&gt; {
    const oldest = at;
    at = (at + 1) % string.length;
    const height = string[oldest] * between + string[at] * (1 - between);
    string[oldest] = (height + before) / 2 * kept;
    before = height;
    return height;
  };
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="play-notes">
    <xsl:param name="notes" />
    <xsl:param name="shape" />
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, &quot;for (const { pitch, to = pitch, seconds, wave = 'square' } of &quot;, $notes, ') {&#10;')" />
    <xsl:value-of select="$indent" /><xsl:text>  if (pitch) {&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>    const tone = </xsl:text><xsl:if test="$made">waves[wave] ? recorded(waves[wave](pitch), pitch, to, seconds) : </xsl:if><xsl:if test="$hisses">wave === 'noise' ? hiss(pitch, to, seconds) : </xsl:if><xsl:text>speakers.createOscillator();&#10;</xsl:text>
    <xsl:variable name="further"><xsl:if test="$hisses or $made"><xsl:text>  </xsl:text></xsl:if></xsl:variable>
    <xsl:if test="$hisses or $made">
      <xsl:value-of select="concat($indent, '    if (')" />
      <xsl:if test="$made">!waves[wave]</xsl:if>
      <xsl:if test="$made and $hisses"> &amp;&amp; </xsl:if>
      <xsl:if test="$hisses">wave !== 'noise'</xsl:if>
      <xsl:text>) {&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($indent, $further, '    tone.type = wave;&#10;')" />
    <xsl:value-of select="concat($indent, $further, '    tone.frequency.setValueAtTime(pitch, at);&#10;')" />
    <xsl:value-of select="concat($indent, $further, '    tone.frequency.exponentialRampToValueAtTime(to, at + seconds);&#10;')" />
    <xsl:if test="$hisses or $made"><xsl:value-of select="concat($indent, '    }&#10;')" /></xsl:if>
    <xsl:value-of select="$indent" /><xsl:text>    const loudness = speakers.createGain();&#10;</xsl:text>
    <xsl:choose>
      <xsl:when test="$shaped"><xsl:value-of select="concat($indent, '    loudness.gain.setValueCurveAtTime(loudnessAlong(seconds, sound.volume ?? 0.3, ', $shape, '), at, seconds);&#10;')" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$indent" /><xsl:text>    loudness.gain.setValueAtTime(0, at);&#10;</xsl:text>
        <xsl:value-of select="$indent" /><xsl:text>    loudness.gain.linearRampToValueAtTime(sound.volume ?? 0.3, at + 0.002);&#10;</xsl:text>
        <xsl:value-of select="$indent" /><xsl:text>    loudness.gain.setValueAtTime(sound.volume ?? 0.3, at + seconds - 0.002);&#10;</xsl:text>
        <xsl:value-of select="$indent" /><xsl:text>    loudness.gain.linearRampToValueAtTime(0, at + seconds);&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="$indent" /><xsl:text>    tone.connect(loudness).connect(sound.panner);&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>    tone.start(at);&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>    tone.stop(at + seconds);&#10;</xsl:text>
    <xsl:if test="$loops"><xsl:value-of select="concat($indent, '    tone.ends = at + seconds;&#10;')" /></xsl:if>
    <xsl:value-of select="$indent" /><xsl:text>    sound.tones.push(tone);&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>  }&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>  at += seconds;&#10;</xsl:text>
    <xsl:value-of select="$indent" /><xsl:text>}&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
