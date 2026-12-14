# 🎵 Music Meta Mode 🎵
A simple emacs UI for editing music metadata. Requires `ffmpeg` in order to work.

```elisp
(use-package music-meta-mode
  :straight (music-meta-mode :type git :host github :repo "elshadore/music-meta-mode")
  :config
  ;; Enabling `dired-open' to work with `music-meta-mode'.
  (add-hook 'dired-open-functions #'dired-open-call-function-by-extension)
  (add-to-list 'dired-open-extensions-elisp '("mp3" . music-meta-open)))
```

