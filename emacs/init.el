;;; init.el --- Minimal Emacs configuration -*- lexical-binding: t; -*-

;;; Commentary:
;; A small, native package.el/use-package configuration for an
;; Org-mode and Evil-centric workflow.

;;; Code:

;;; Packages

(require 'package)
(setq package-archives
      '(("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa"  . "https://melpa.org/packages/"))
      package-archive-priorities
      '(("gnu" . 30) ("nongnu" . 20) ("melpa" . 10)))
(package-initialize)

(unless package-archive-contents
  (package-refresh-contents))

(require 'use-package)
(setq use-package-always-ensure nil)

;; Keep Customize out of init.el.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file :noerror)

;; These must be set before Org and Solarized are loaded.
(setq org-replace-disputed-keys t
      solarized-use-variable-pitch nil)

;;; Appearance and behaviour

(defvar my/font-family "Maple Mono NF"
  "Preferred default font family, matching kitty's font_family.")

;; Setting :font to a missing family signals an error; :family does not.
(when (display-graphic-p)
  (if (and (ignore-errors (find-font (font-spec :family my/font-family)))
           (memq my/font-family (font-family-list)))
      (set-face-attribute 'default nil :family my/font-family :height 160)
    (display-warning
     'my/init
     (format "Font %s not found; install Maple Mono NF" my/font-family)
     :warning)))

(menu-bar-mode -1)
(scroll-bar-mode -1)
(tool-bar-mode -1)
(blink-cursor-mode 1)

(setq scroll-preserve-screen-position t
      mouse-wheel-scroll-amount '(1 ((shift) . 1))
      mouse-wheel-progressive-speed nil
      ispell-dictionary "british")

;; Terminal bells are indistinguishable from agent-done bells in tmux.
(defun my/ring-bell ()
  "Ring only in graphical frames; keep terminal bells out of tmux."
  (when (display-graphic-p)
    (let ((ring-bell-function nil))
      (ding))))
(setq ring-bell-function #'my/ring-bell)

;; Emacs already prompts to save modified buffers; only warn about live
;; processes (vterm, pi), not about exiting an idle session.
(setq confirm-kill-processes t)

(setq-default truncate-lines t)

;; Line numbers, except where they are noise.
(require 'display-line-numbers)

(defvar my/line-number-exempt-modes
  '(vterm-mode eshell-mode shell-mode term-mode ansi-term-mode
    comint-mode doc-view-mode)
  "Major modes in which to leave line numbers off.")

(defun my/display-line-numbers--turn-on ()
  "Turn on `display-line-numbers-mode' outside exempt modes."
  (unless (or (minibufferp)
              (apply #'derived-mode-p my/line-number-exempt-modes))
    (display-line-numbers-mode)))

(advice-add 'display-line-numbers--turn-on :override
            #'my/display-line-numbers--turn-on)
(global-display-line-numbers-mode 1)

;; Whitespace: tolerate one blank line at EOF.
(setq whitespace-style '(face trailing tabs lines-tail empty)
      whitespace-empty-at-eob-regexp "^[ \t\n]\\([ \t\n]+\\)\\'")

(defun my/whitespace-no-lines-tail ()
  "Don't highlight the tail of long lines in prose modes."
  (setq-local whitespace-style (delq 'lines-tail whitespace-style)))

(dolist (hook '(markdown-mode-hook gfm-mode-hook web-mode-hook org-mode-hook))
  (add-hook hook #'my/whitespace-no-lines-tail))

(global-whitespace-mode 1)

;; Trim trailing whitespace on save.
(add-hook 'before-save-hook #'delete-trailing-whitespace)

;;; Evil

(defun my/evil-normal-q ()
  "Quit read-only buffers; otherwise record a macro as Vim's q does."
  (interactive)
  (if (or buffer-read-only (derived-mode-p 'special-mode))
      (quit-window)
    (call-interactively #'evil-record-macro)))

(defun my/evil-quit ()
  "Kill a saved file buffer, or quit a special buffer."
  (interactive)
  (cond
   ((not (buffer-file-name))
    (quit-window))
   ((buffer-modified-p)
    (user-error "No write since last change"))
   (t
    (kill-buffer (current-buffer)))))

(defun my/evil-save-and-quit ()
  "Save the current file buffer and kill it."
  (interactive)
  (unless (buffer-file-name)
    (user-error "Buffer is not visiting a file"))
  (save-buffer)
  (kill-buffer (current-buffer)))

(use-package evil
  :ensure t
  :init
  (setq evil-respect-visual-line-mode t)
  :config
  (setq evil-undo-system 'undo-redo)
  (evil-set-undo-system 'undo-redo)
  (evil-mode 1)
  (setq evil-emacs-state-modes
        (delq 'ibuffer-mode
              (delq 'recentf-dialog-mode evil-emacs-state-modes)))
  (dolist (mode '(image-mode
                  image-dired-thumbnail-mode
                  image-dired-display-image-mode))
    (add-to-list 'evil-emacs-state-modes mode))
  (define-key evil-normal-state-map (kbd "q") #'my/evil-normal-q)
  (evil-ex-define-cmd "q[uit]" #'my/evil-quit)
  (evil-ex-define-cmd "wq" #'my/evil-save-and-quit))

;;; Org

(defvar my/org-directory (expand-file-name "~/Org")
  "Directory holding the Org agenda files.")

;; A missing directory must not break startup or the dashboard.
(unless (file-directory-p my/org-directory)
  (display-warning 'my/init
                   (format "%s does not exist; the agenda will be empty"
                           my/org-directory)
                   :warning))

(use-package org
  :ensure nil
  :init
  (setq org-agenda-files
        (append
         (list (expand-file-name "planner.org" my/org-directory))
         (mapcar (lambda (dir) (expand-file-name dir my/org-directory))
                 '("finance" "projects")))
        org-agenda-skip-unavailable-files t
        org-todo-keywords
        '((sequence "MAYBE(m)" "TODO(t)" "NEXT(n)" "WAITING(w)"
                   "|" "DONE(d)" "CANCELLED(c)"))
        org-startup-indented t
        org-hide-emphasis-markers t
        org-image-actual-width '(300)
        org-cycle-include-plain-lists 'integrate)
  :hook
  (org-mode . visual-line-mode)
  :config
  (setq org-startup-with-inline-images t)
  (require 'org-habit))

(use-package org-superstar
  :ensure t
  :init
  (setq org-superstar-special-todo-items t)
  :hook
  (org-mode . org-superstar-mode))

;; Org-aware Evil bindings: TAB/S-TAB cycling, structural editing, agenda keys.
(use-package evil-org
  :ensure t
  :after org
  :hook
  (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

;; A terminal reports Tab as C-i, which Evil binds to jump-forward. Give Org
;; its cycling key back without losing the jump binding in other modes.
(with-eval-after-load 'evil-org
  (evil-define-key 'normal 'evil-org-mode (kbd "C-i") #'org-cycle))

(define-skeleton org-header-skeleton
  "Header info for an Org file."
  "Title: "
  "#+TITLE: " str "\n"
  "#+AUTHOR: " user-full-name "\n"
  "#+DATE: " (format-time-string "%Y-%m-%d") "\n"
  "#+STARTUP: content\n")

(global-set-key (kbd "C-S-<f1>") #'org-header-skeleton)

;;; Themes

(use-package color-theme-sanityinc-tomorrow :ensure t :defer t)
(use-package afternoon-theme :ensure t :defer t)
(use-package nord-theme :ensure t :defer t)
(use-package kosmos-theme :ensure t :defer t)
(use-package solarized-theme :ensure t :defer t)
(use-package leuven-theme :ensure t :defer t)

(use-package theme-looper
  :ensure t
  :config
  (theme-looper-set-favorite-themes
   '(sanityinc-tomorrow-eighties
     sanityinc-tomorrow-night
     sanityinc-tomorrow-day
     afternoon
     nord
     kosmos
     solarized-dark
     solarized-light
     leuven
     leuven-dark
     *default*))
  (global-set-key (kbd "C-|") #'theme-looper-select-theme)
  (global-set-key (kbd "C-M-|") #'theme-looper-select-theme-from-all))

(defvar my/theme-dark 'sanityinc-tomorrow-night)
(defvar my/theme-light 'leuven)

(defun my/system-color-scheme ()
  "Return `dark' or `light' from the desktop setting, or nil."
  (when (executable-find "gsettings")
    (let ((value (string-trim
                  (shell-command-to-string
                   "gsettings get org.gnome.desktop.interface color-scheme"))))
      (cond ((string-match-p "prefer-dark" value) 'dark)
            ((string-match-p "prefer-light" value) 'light)
            ((string-match-p "default" value) 'light)))))

(defun my/apply-system-theme (&optional scheme)
  "Load the theme matching SCHEME, or the current system scheme."
  (interactive)
  (let ((theme (pcase (or scheme (my/system-color-scheme))
                 ('dark my/theme-dark)
                 ('light my/theme-light)
                 (_ my/theme-dark))))
    (unless (memq theme custom-enabled-themes)
      (theme-looper-enable-theme theme))))

(defun my/watch-color-scheme ()
  "Switch themes when the desktop toggles light/dark."
  (when (executable-find "gsettings")
    (let ((proc (start-process "gsettings-color-scheme" nil
                               "gsettings" "monitor"
                               "org.gnome.desktop.interface" "color-scheme")))
      ;; A live process would otherwise trigger the exit prompt.
      (set-process-query-on-exit-flag proc nil)
      (set-process-filter
       proc (lambda (_proc _output) (my/apply-system-theme))))))

(my/apply-system-theme)
(add-hook 'after-init-hook #'my/watch-color-scheme)

;;; Dashboard and recent files

(use-package dashboard
  :ensure t
  :config
  (setq dashboard-startup-banner
        (expand-file-name "emacs3.png" user-emacs-directory)
        dashboard-image-banner-max-height 200
        dashboard-banner-logo-title (format "Emacs %s" emacs-version)
        dashboard-items '((agenda . 10)
                          (projects . 10)
                          (recents . 10)
                          (bookmarks . 10)
                          (registers . 3))
        dashboard-week-agenda t
        dashboard-agenda-release-buffers t
        dashboard-center-content t
        dashboard-projects-backend 'project-el
        dashboard-icon-type 'all-the-icons
        dashboard-set-heading-icons t
        dashboard-set-file-icons t)
  (dashboard-setup-startup-hook))

;; The startup hooks above only fire when the daemon boots, so the dashboard is
;; drawn in its hidden initial frame. The server consults `initial-buffer-choice'
;; for empty client frames; return the dashboard there so `emacsclient -t' and
;; `-c' open it too, while a client given a file still opens that file.
(defun my/dashboard-initial-buffer ()
  "Open the dashboard as the initial buffer of a new client frame."
  (when (fboundp 'dashboard-open)
    (dashboard-open))
  (get-buffer dashboard-buffer-name))

(setq initial-buffer-choice #'my/dashboard-initial-buffer)

(global-set-key (kbd "C-x C-h") #'dashboard-open)

(setq recentf-max-menu-items 25
      recentf-max-saved-items 100)
(recentf-mode 1)
(global-set-key (kbd "C-x C-r") #'recentf-open-files)

;;; Ibuffer

(use-package ibuffer
  :ensure nil
  :config
  (setq ibuffer-expert t
        ibuffer-show-empty-filter-groups nil
        ibuffer-saved-filter-groups
        '(("home"
           ("Clojure" (mode . clojure-mode))
           ("Clojure REPL" (or (name . "\\*cider")
                               (name . "\\*nrepl")))
           ("Data" (or (filename . "csv")
                       (filename . "json$")))
           ("Dired" (mode . dired-mode))
           ("Docs" (mode . doc-view-mode))
           ("emacs-config" (or (filename . "dotfiles/emacs")
                               (filename . "init.el")
                               (filename . "emacs-config")))
           ("Images" (or (mode . image-mode)
                         (name . "\\*image-dired")))
           ("Magit" (or (name . "\\*magit")
                        (mode . magit-log-mode)
                        (mode . magit-status-mode)
                        (mode . magit-diff-mode)
                        (mode . magit-process-mode)
                        (mode . magit-revision-mode)))
           ("Org" (or (mode . org-mode)
                      (filename . "Org")))
           ("Python" (or (mode . python-mode)
                         (mode . anaconda-mode)
                         (name . "\\*Python\\*")
                         (name . "\\*gud-pdb\\*")
                         (name . "\\*Anaconda\\*")
                         (name . "\\*anaconda-mode\\*")))
           ("Shells" (or (mode . eshell-mode)
                         (mode . bash-mode)
                         (mode . sh-mode)
                         (mode . shell-mode)))
           ("Web" (or (mode . web-mode)
                      (mode . html-mode)
                      (mode . js2-mode)
                      (mode . css-mode)
                      (mode . gfm-mode)))
           ("Help" (or (name . "\\*Help\\*")
                       (name . "\\*Apropos\\*")
                       (name . "\\*info\\*"))))))
  :hook
  (ibuffer-mode . (lambda ()
                    (ibuffer-auto-mode 1)
                    (ibuffer-switch-to-saved-filter-groups "home"))))

(global-set-key (kbd "C-x C-b") #'ibuffer)

;;; Magit

(use-package magit
  :ensure t
  :bind ("C-x g" . magit-status))

;; Evil bindings for Magit's status, log, diff, and process buffers.
(use-package evil-collection
  :ensure t
  :after magit
  :config
  (evil-collection-init '(magit dired)))

;;; Dired

(setq dired-listing-switches "-laXhG --group-directories-first"
      dired-auto-revert-buffer t)

(add-hook 'dired-mode-hook (lambda () (auto-revert-mode 1)))

(use-package all-the-icons
  :ensure t
  :if (display-graphic-p))

(use-package dirvish
  :ensure t
  :bind
  (("C-x C-d" . dirvish)        ; replaces list-directory (trivial builtin)
   ("C-x C-j" . dirvish-side))  ; sidebar toggle; dired-x not loaded, key free
  :config
  ;; ELPA packaging leaves extensions/ off load-path; add it before the requires.
  (add-to-list 'load-path
               (expand-file-name "extensions"
                                 (file-name-directory (locate-library "dirvish"))))
  (setq dirvish-attributes
        (if (display-graphic-p)
            '(subtree-state all-the-icons collapse vc-state file-size file-time)
          '(subtree-state collapse vc-state file-size file-time)))
  (require 'dirvish-side)
  (require 'dirvish-narrow)
  (require 'dirvish-peek)
  (dirvish-override-dired-mode)   ; M-x dired / dired-other-window open as dirvish
  (dirvish-peek-mode)             ; previews inside the C-x C-f minibuffer prompt
  (evil-define-key 'normal dirvish-mode-map
    "," #'dirvish-dispatch        ; transient cheat-sheet menu
    "s" #'dirvish-narrow
    "q" #'dirvish-quit))          ; wins over evil-collection's q → quit-window

;;; Terminals

(defun my/vterm-fish ()
  "Open a fish shell in vterm."
  (interactive)
  (let ((vterm-shell (or (executable-find "fish") shell-file-name)))
    (vterm)))

(defun my/pi ()
  "Run the pi coding agent in a dedicated vterm buffer."
  (interactive)
  (let ((pi (executable-find "pi")))
    (unless pi
      (user-error "The pi executable was not found"))
    (let ((vterm-shell pi)
          (vterm-buffer-name "*pi*"))
      (vterm t))))

(use-package vterm
  :ensure t
  :defer t
  :init
  (setq vterm-kill-buffer-on-exit t
        vterm-max-scrollback 10000)
  :bind
  (("C-c t" . my/vterm-fish)
   ("C-c p" . my/pi)))

;;; Idle highlighting

(use-package idle-highlight-mode
  :ensure t
  :hook
  (prog-mode . (lambda ()
                 (idle-highlight-mode 1)
                 (setq-local idle-highlight-exclude-point t))))

;;; Window movement

(global-set-key (kbd "C-S-h") #'windmove-left)
(global-set-key (kbd "C-S-l") #'windmove-right)
(global-set-key (kbd "C-S-k") #'windmove-up)
(global-set-key (kbd "C-S-j") #'windmove-down)

(provide 'init)
;;; init.el ends here
