module Issue8562 where

foo : {x : Type} → Type
foo {x = bla!} = {!!}
