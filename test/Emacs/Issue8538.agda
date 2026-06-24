module Issue8538 where

test : Type
test = {! --foo !}

A : Type
A = {!
  Set
  {- type -}
  !}
