module Issue8494 where

open import Agda.Builtin.Char
open import Agda.Builtin.String

char-goal : Char
char-goal = '?'

string-goal : String
string-goal = "?"

string-interaction-point : String
string-interaction-point = " {!!} "

goal : Type
goal = {!!}

goal2 : Type
goal2 = {!!}
