--  Ova_Fmt.Markup - the emphasis in the YAML's prose, for the formats
--  that set it themselves: -S, which typesets it in troff's faces,
--  and -X, whose form fields can't show it and drop its markers.
--
--  The YAML's prose is reST or Markdown, which the other formats pass
--  through. Only emphasis is read, as Markdown writes it: *italic*,
--  **bold**, ***bold italic*** (reST has no bold italic; docutils
--  reads ***x*** as bold *x*). An opening run of one to three
--  asterisks comes at the start, or after a blank, an ASCII
--  punctuation character or U+2000 .. U+206F (dashes, quotes), and is
--  followed by a non-blank; it is closed by the next run of as many
--  asterisks that follows a non-blank and is followed by the end, a
--  blank, ASCII punctuation or U+2000 .. U+206F, before the end of
--  the paragraph (an LF: Format_Common.Reflow puts one between
--  paragraphs). Emphasis doesn't nest: asterisks inside a span are
--  text. A run with no closer, or of four or more, is text, as is
--  "5 * 3". "\*" is an asterisk and "\\" a backslash, as in both
--  markups; any other backslash is itself.
--
--  Decided by the user (2026-12-13): *, ** and *** only; \* honored;
--  -X drops the markers.

package Ova_Fmt.Markup is

   type Mark is
     (Hidden,       --  a marker, or the backslash of an escape
      Plain,
      Italic,
      Bold,
      Bold_Italic);

   subtype Emphasis is Mark range Italic .. Bold_Italic;

   type Mark_Array is array (Positive range <>) of Mark;

   function Marks (Text : String) return Mark_Array;
   --  Each byte of Text's mark, with Text's bounds. The bytes inside
   --  a span, blanks included, have its emphasis.

   function Strip (Text : String) return String;
   --  Text without its Hidden bytes: what a reader sees, without the
   --  emphasis.

   function Literal (Text : String) return String;
   --  Text with each `\` and `*` escaped, so that Marks finds none of
   --  it Hidden and all of it Plain: for text that isn't markup (a
   --  name, an NPC type) joined to text that is.

   function Marker (E : Emphasis) return String;
   --  "*", "**" or "***".

end Ova_Fmt.Markup;
