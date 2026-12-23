<?xml version="1.0" encoding="UTF-8"?>
<!-- sounds.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's <sounds>, notes played on the browser's oscillators, and <play>. A
     sound played again starts again, and one that follows is heard from where
     across the window the thing that played it is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="game/sounds | sounds/sound | sound/@name | sound/@wave | sound/volume | sound/note | note/@pitch | note/@to | note/@wave | sound/rest
      | sound/pan | pan/follow" mode="knows" />
  <xsl:template match="collision/play | action/play | input/play | condition/play | timer/play | then/play | play/@sound" mode="knows" />

  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <xsl:variable name="hisses" select="boolean($sounds//@wave[. = 'noise'])" />

  <xsl:template match="play" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat(&quot;playSound('&quot;, @sound, &quot;'&quot;)" />
    <xsl:if test="$it != '' and $sounds[@name = current()/@sound]/pan/follow"><xsl:value-of select="concat(', ', $it)" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="sounds">
    <xsl:if test="$sounds and //play">
      <xsl:text>
// The sounds: the notes of each, how high (in hertz), what they slide to and
// how many seconds long.
const sounds = {
</xsl:text>
      <xsl:for-each select="$sounds">
        <xsl:value-of select="concat(&quot;  '&quot;, @name, &quot;': {&quot;)" />
        <xsl:if test="volume"><xsl:value-of select="concat(' volume: ', number(volume), ',')" /></xsl:if>
        <xsl:if test="pan/follow"> follows: true,</xsl:if>
        <xsl:if test="pan[not(*)]"><xsl:value-of select="concat(' pan: ', number(pan), ',')" /></xsl:if>
        <xsl:text> notes: [</xsl:text>
        <xsl:for-each select="note | rest">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>{ </xsl:text>
          <xsl:if test="self::note">
            <xsl:text>pitch: </xsl:text><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="@pitch" /></xsl:call-template><xsl:text>, </xsl:text>
            <xsl:if test="@to"><xsl:text>to: </xsl:text><xsl:call-template name="hertz"><xsl:with-param name="pitch" select="@to" /></xsl:call-template><xsl:text>, </xsl:text></xsl:if>
            <xsl:variable name="wave" select="(@wave | ../@wave[not(current()/@wave)])[1]" />
            <xsl:if test="$wave and $wave != 'square'"><xsl:value-of select="concat(&quot;wave: '&quot;, $wave, &quot;', &quot;)" /></xsl:if>
          </xsl:if>
          <xsl:value-of select="concat('seconds: ', number(.), ' }')" />
        </xsl:for-each>
        <xsl:text>] },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};

// A browser lets a page be heard only once a key has been pressed.
let speakers;
addEventListener('keydown', () => { speakers ??= new AudioContext(); });

// Plays a sound from its start, each note rising and falling over two
// thousandths of a second so that it does not click.
function playSound(name</xsl:text><xsl:if test="$sounds/pan/follow">, thing</xsl:if><xsl:text>) {
  if (!speakers) return;
  const sound = sounds[name];
  sound.tones?.forEach(tone => tone.stop());
  sound.tones = [];
  sound.panner ??= speakers.createStereoPanner();
  sound.panner.connect(speakers.destination);
  sound.panner.pan.value = sound.pan ?? 0;
</xsl:text>
      <xsl:if test="$sounds/pan/follow"><xsl:text>  if (sound.follows) sound.thing = thing;&#10;</xsl:text></xsl:if>
      <xsl:text>  let at = speakers.currentTime;
  for (const { pitch, to = pitch, seconds, wave = 'square' } of sound.notes) {
    if (pitch) {
      const tone = </xsl:text><xsl:if test="$hisses">wave === 'noise' ? hiss(pitch, to, seconds) : </xsl:if><xsl:text>speakers.createOscillator();
</xsl:text>
      <xsl:choose>
        <xsl:when test="$hisses">
          <xsl:text>      if (wave !== 'noise') {
        tone.type = wave;
        tone.frequency.setValueAtTime(pitch, at);
        tone.frequency.exponentialRampToValueAtTime(to, at + seconds);
      }
</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>      tone.type = wave;
      tone.frequency.setValueAtTime(pitch, at);
      tone.frequency.exponentialRampToValueAtTime(to, at + seconds);
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>      const loudness = speakers.createGain();
      loudness.gain.setValueAtTime(0, at);
      loudness.gain.linearRampToValueAtTime(sound.volume ?? 0.3, at + 0.002);
      loudness.gain.setValueAtTime(sound.volume ?? 0.3, at + seconds - 0.002);
      loudness.gain.linearRampToValueAtTime(0, at + seconds);
      tone.connect(loudness).connect(sound.panner);
      tone.start(at);
      tone.stop(at + seconds);
      sound.tones.push(tone);
    }
    at += seconds;
  }
}
</xsl:text>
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
</xsl:stylesheet>
