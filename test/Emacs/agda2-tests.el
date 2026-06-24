;;; agda2-tests --- Preamble for `agda2-mode' emacs tests. -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; This file provides a collection of helper functions for testing
;; `agda2-mode'.

;;; Code:
(require 'cl-lib)

;; Activating input methods causes Emacs to print a bunch
;; of blank lines when in batch mode, so we replace
;; `activate-input-method' and `agda-input-setup' with no-ops.
;;
;; This *must* be done before we `require' `agda2-mode', as
;; loading the file calls `agda-input-setup'.
(advice-add 'activate-input-method :override #'ignore)
(advice-add 'agda-input-setup :override #'ignore)

(require 'agda2-mode)

(defun agda2-test@agda2-go-wait (&rest _)
  "Advice for `agda2-go' that waits until all responses have been recieved."
  (while (or agda2-in-progress agda2-highlight-in-progress agda2-last-responses)
    (accept-process-output agda2-process)))

(defun agda2-test@log-make-goal (p q n)
  ;; checkdoc-params: (p q n)
  "Advice for `agda2-make-goal' that logs out goal positions."
  (princ (list 'agda2-make-goal p q n))
  (terpri))

(defun agda2-test-synchronize-commands ()
  "Make `agda2-mode' wait for a response after each command."
  (advice-add 'agda2-go :after #'agda2-test@agda2-go-wait))

(defun agda2-test-log-goal-positions ()
  "Log all goals created via `agda2-make-goal' to stdout."
  (advice-add 'agda2-make-goal :before #'agda2-test@log-make-goal))

(defmacro agda2-deftest (file &rest body)
  "Declare a test of `agda2-mode'."
  (declare (debug body) (indent 1))
  `(progn
     (agda2-test-synchronize-commands)
     (agda2-test-log-goal-positions)
     (let ((enable-dir-local-variables nil)
           (enable-local-variables :all))
      (with-current-buffer (find-file ,file)
       ,@body))))

(defun agda2-test-log (format-string &rest args)
  ;; checkdoc-params: (format-string args)
  "Write a formatted message."
  (princ (format format-string args))
  (terpri))

(provide 'agda2-tests)
;;; agda2-tests.el ends here
