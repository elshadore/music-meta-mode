# 🎵 Music Meta Mode 🎵
A simple emacs UI for editing music metadata. Requires `ffmpeg` in order to work.

```elisp
;; Basic Configuration
(use-package music-meta-mode
  :straight (music-meta-mode :type git :host github :repo "elshadore/music-meta-mode"))
  
;; Enabling for use with `dired-open'.
(use-package music-meta-mode
  :straight (music-meta-mode :type git :host github :repo "elshadore/music-meta-mode")
  :after dired-open
  :config
  (add-hook 'dired-open-functions #'dired-open-call-function-by-extension)
  (add-to-list 'dired-open-extensions-elisp '("mp3" . music-meta-open)))
```

