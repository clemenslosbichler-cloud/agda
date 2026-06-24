{-# OPTIONS_GHC -Wunused-imports #-}

-- | Integration tests for the emacs mode.
module Emacs.Tests
  ( tests
  , emacsDependentTests
  ) where

import Control.Concurrent (forkIO)
import Control.Monad

import Data.Text.IO qualified as T

import Agda.Utils.Monad

import System.Directory
import System.Environment (getEnvironment)
import System.FilePath
import System.IO
import System.Process qualified as Proc

import Test.Tasty
import Test.Tasty.Silver.Advanced
  ( goldenTest1
  , GShow (..)
  )
import Test.Tasty.Silver.Filter (RegexFilter (RFInclude))

import Utils

testDir :: FilePath
testDir = "test" </> "Emacs"

tests :: IO TestTree
tests =
  testGroup "Emacs" <$> do
  inpFiles <- filterM hasEmacsFile =<< getAgdaFilesInDir Rec testDir
  pure (mkEmacsTest testDir <$> inpFiles)
  where
    hasEmacsFile :: FilePath -> IO Bool
    hasEmacsFile agdaFile = doesFileExist (dropAgdaExtension agdaFile <.> "el")

emacsDependentTests :: [RegexFilter]
emacsDependentTests =
  [ disable "Emacs/.*"
  ]
  where disable = RFInclude

-- | Create an emacs interaction test.
mkEmacsTest
  :: FilePath -- ^ Test directory.
  -> FilePath -- ^ Input file (an Agda file).
  -> TestTree
mkEmacsTest testDir agdaFile =
  goldenTest1
    testName
    (readTextFileMaybe goldenFile)
    doRun
    textDiff
    ShowText
    (writeTextFile goldenFile)
  where
    testName = takeFileName agdaFile
    baseName = dropAgdaExtension agdaFile
    goldenFile = baseName <.> "out"
    emacsTestFile = takeFileName baseName <.> "el"
    interfaceFile = baseName <.> "agdai"

    doRun = do
      env <- getEnvironment
      let agdaBin  = getAgdaBin env
      let emacsBin = getEmacsBin env

      -- Clean up .mki files
      whenM (doesFileExist interfaceFile) do
        removeFile interfaceFile

      -- We need to make this absolute, as we are going to be changing our working directory.
      emacsModeDir <- makeAbsolute "src/data/emacs-mode"
      let emacsArgs =
            [ "-Q", "--batch"
            , "--directory", emacsModeDir
            , "--directory", "."
            , "--eval", "(setq agda2-program-name \"" <> agdaBin <> "\")"
            , "--load", emacsTestFile
            ]
      (pipeRead, pipeWrite) <- Proc.createPipe
      hSetBuffering pipeWrite NoBuffering
      let emacsProcSpec =
            (Proc.proc emacsBin emacsArgs)
            { Proc.cwd = Just testDir
            , Proc.std_out = Proc.UseHandle pipeWrite
            , Proc.std_err = Proc.UseHandle pipeWrite
            , Proc.std_in = Proc.CreatePipe
            }

      Proc.withCreateProcess emacsProcSpec \(Just emacsStdin) _ _ ph -> do
        void $ forkIO (hClose emacsStdin *> void (Proc.waitForProcess ph))
        T.hGetContents pipeRead
