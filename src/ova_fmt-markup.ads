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

   function In_Italic (Text : String; Has_Bold_Italic : Boolean) return String;
   --  Text wrapped in *italic*, for the formats that set a tagline, a
   --  summary, an attack's description or -i's abilities in italic
   --  (Format_Common.Italic), with Text's own emphasis reversed, as
   --  type sets emphasis inside italic: *x* in roman, **x** in bold
   --  italic, ***x*** in bold. Neither markup nests, so the wrapper is
   --  closed before each span and opened again after it: "the train
   --  *Patient Grace* for years" is "*the train* Patient Grace *for
   --  years*". A marker must have a blank (or the end) on its outer
   --  side to be read as one, so the change of face is made only
   --  between words: a word that holds any emphasis is set wholly in
   --  that emphasis's reversed face ("*Grace*'s" is a roman "Grace's",
   --  as a ship's name's possessive is set). Bold italic is "***", or
   --  "**", bold, without Has_Bold_Italic: reST has none, and docutils
   --  reads ***x*** as bold *x. Escapes are kept, both markups read
   --  them, and an asterisk that is text is escaped: pandoc's own
   --  Markdown closes an italic at the "* " of "*at 5 * 3 ...*",
   --  CommonMark and docutils don't. Text with no emphasis and no
   --  asterisk is "*" & Text & "*", as before.
   --  Decided by the user (2026-12-13).

end Ova_Fmt.Markup;
