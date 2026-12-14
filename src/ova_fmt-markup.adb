with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body Ova_Fmt.Markup is

   function Is_Blank (C : Character) return Boolean is
     (C = ' ' or else C = ASCII.HT or else C = ASCII.LF or else C = ASCII.CR);

   function Is_Punctuation (C : Character) return Boolean is
     (C in '!' .. '/' | ':' .. '@' | '[' .. '`' | '{' .. '~');

   --  U+2000 .. U+206F, General Punctuation, starts at Text (I): E2 80
   --  or E2 81, then a continuation byte.
   function General_Punctuation_At (Text : String; I : Positive) return Boolean is
     (I + 2 <= Text'Last
      and then Character'Pos (Text (I)) = 16#E2#
      and then Character'Pos (Text (I + 1)) in 16#80# .. 16#81#
      and then Character'Pos (Text (I + 2)) in 16#80# .. 16#BF#);

   --  What may come before an opener: the start, a blank, punctuation.
   function Opens_After (Text : String; I : Positive) return Boolean is
     (I = Text'First
      or else Is_Blank (Text (I - 1))
      or else Is_Punctuation (Text (I - 1))
      or else (I - 3 >= Text'First and then General_Punctuation_At (Text, I - 3)));

   --  What may come after a closer: the end, a blank, punctuation.
   function Closes_Before (Text : String; I : Positive) return Boolean is
     (I > Text'Last
      or else Is_Blank (Text (I))
      or else Is_Punctuation (Text (I))
      or else General_Punctuation_At (Text, I));

   function Is_Escape (Text : String; I : Positive) return Boolean is
     (Text (I) = '\' and then I < Text'Last
      and then (Text (I + 1) = '*' or else Text (I + 1) = '\'));

   --  The last index of the run of asterisks starting at Text (I).
   function Run_End (Text : String; I : Positive) return Positive is
      J : Positive := I;
   begin
      while J < Text'Last and then Text (J + 1) = '*' loop
         J := J + 1;
      end loop;
      return J;
   end Run_End;

   --  The start of the closer of a run of N asterisks, searched for
   --  from From; 0 if there is none before the paragraph ends.
   function Closer (Text : String; From : Positive; N : Positive) return Natural is
      I : Positive := From;
      J : Positive;
   begin
      while I <= Text'Last loop
         if Text (I) = ASCII.LF then
            return 0;
         elsif Is_Escape (Text, I) then
            I := I + 2;
         elsif Text (I) = '*' then
            J := Run_End (Text, I);
            if J - I + 1 = N and then not Is_Blank (Text (I - 1))
              and then Closes_Before (Text, J + 1)
            then
               return I;
            end if;
            I := J + 1;
         else
            I := I + 1;
         end if;
      end loop;
      return 0;
   end Closer;

   function Marks (Text : String) return Mark_Array is
      Result : Mark_Array (Text'Range) := (others => Plain);
      Cur    : Mark := Plain;   --  the open span's, or Plain
      Close  : Natural := 0;    --  where the open span's closer starts
      N      : Natural := 0;    --  its length
      I      : Positive := Text'First;
      J      : Positive;
   begin
      while I <= Text'Last loop
         if Cur /= Plain and then I = Close then
            Result (I .. I + N - 1) := (others => Hidden);
            I := I + N;
            Cur := Plain;
         elsif Is_Escape (Text, I) then
            Result (I) := Hidden;
            Result (I + 1) := Cur;
            I := I + 2;
         elsif Text (I) = '*' and then Cur = Plain then
            J := Run_End (Text, I);
            N := J - I + 1;
            Close := 0;
            if N <= 3 and then Opens_After (Text, I)
              and then J < Text'Last and then not Is_Blank (Text (J + 1))
            then
               Close := Closer (Text, J + 1, N);
            end if;
            if Close > 0 then
               Result (I .. J) := (others => Hidden);
               Cur := (case N is when 1 => Italic, when 2 => Bold, when others => Bold_Italic);
            else
               Result (I .. J) := (others => Plain);
            end if;
            I := J + 1;
         else
            Result (I) := Cur;
            I := I + 1;
         end if;
      end loop;
      return Result;
   end Marks;

   function Strip (Text : String) return String is
      M      : constant Mark_Array := Marks (Text);
      Result : Unbounded_String;
   begin
      for I in Text'Range loop
         if M (I) /= Hidden then
            Append (Result, Text (I));
         end if;
      end loop;
      return To_String (Result);
   end Strip;

   function Literal (Text : String) return String is
      Result : Unbounded_String;
   begin
      for C of Text loop
         if C = '\' or else C = '*' then
            Append (Result, '\');
         end if;
         Append (Result, C);
      end loop;
      return To_String (Result);
   end Literal;

   function Marker (E : Emphasis) return String is
     (case E is when Italic => "*", when Bold => "**", when Bold_Italic => "***");

   function In_Italic (Text : String; Has_Bold_Italic : Boolean) return String is
      type Face is (Roman, Ital, Bld, Bld_Ital);

      M       : constant Mark_Array := Marks (Text);
      Result  : Unbounded_String;
      Blanks  : Unbounded_String;   --  those before the next word
      Open    : Boolean := False;   --  whether a run of words has begun
      Cur     : Face := Ital;       --  that run's face
      I       : Positive := Text'First;
      J       : Positive;
      F       : Face;

      function Is_Marker (K : Positive) return Boolean is
        (M (K) = Hidden and then Text (K) = '*');

      --  An asterisk that is text, not already escaped.
      function Is_Bare (K : Positive) return Boolean is
        (M (K) /= Hidden and then Text (K) = '*'
         and then not (K > Text'First and then M (K - 1) = Hidden));

      --  Text (A .. B) without its markers, and with its bare asterisks
      --  escaped.
      function Body_Of (A, B : Positive) return String is
         R : Unbounded_String;
      begin
         for K in A .. B loop
            if Is_Bare (K) then
               Append (R, '\');
            end if;
            if not Is_Marker (K) then
               Append (R, Text (K));
            end if;
         end loop;
         return To_String (R);
      end Body_Of;

      function Opener (F : Face) return String is
        (case F is
            when Roman    => "",
            when Ital     => "*",
            when Bld      => "**",
            when Bld_Ital => (if Has_Bold_Italic then "***" else "**"));

      --  The face of the word Text (A .. B): its first emphasis's,
      --  reversed, or italic.
      function Word_Face (A, B : Positive) return Face is
      begin
         for K in A .. B loop
            case M (K) is
               when Italic      => return Roman;
               when Bold        => return Bld_Ital;
               when Bold_Italic => return Bld;
               when Plain | Hidden => null;
            end case;
         end loop;
         return Ital;
      end Word_Face;
   begin
      if (for all K in Text'Range => not Is_Marker (K)) then
         return "*" & Body_Of (Text'First, Text'Last) & "*";
      end if;
      while I <= Text'Last loop
         if Is_Blank (Text (I)) then
            Append (Blanks, Text (I));
            I := I + 1;
         else
            J := I;
            while J < Text'Last and then not Is_Blank (Text (J + 1)) loop
               J := J + 1;
            end loop;
            F := Word_Face (I, J);
            if Open and then F /= Cur then
               Append (Result, Opener (Cur));
               Open := False;
            end if;
            Append (Result, Blanks);
            Blanks := Null_Unbounded_String;
            if not Open then
               Append (Result, Opener (F));
               Open := True;
               Cur := F;
            end if;
            Append (Result, Body_Of (I, J));
            I := J + 1;
         end if;
      end loop;
      if Open then
         Append (Result, Opener (Cur));
      end if;
      Append (Result, Blanks);
      return To_String (Result);
   end In_Italic;

end Ova_Fmt.Markup;
