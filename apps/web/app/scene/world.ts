/** What the page tells the 3D scenes. The scenes read it on every frame. */
export const world = {
  /** Which of `words` is on the writing pad. */
  word: 0,
  /** Whether that word has been written, which brings its painting to life. */
  written: false,
  /** Goes up with each finished stroke, for a gust of whatever the word is. */
  strokes: 0,
};
