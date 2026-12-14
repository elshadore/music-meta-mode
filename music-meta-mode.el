;;; music-meta-mode.el --- Edit mp3 metadata with ffmpeg  -*- lexical-binding: t; -*-

;; Package-Requires: ((emacs "29.1"))
;; Keywords: multimedia

;;; Commentary:

;; M-x music-meta-open RET file.mp3 RET, edit the fields, C-c C-c to save.

;;; Code:

(require 'json)

(defgroup music-meta nil
  "Edit mp3 metadata."
  :group 'tools)

(defcustom music-meta-fields
  '(("Artist" . "artist")
    ("Album" . "album")
    ("Title" . "title")
    ("Year" . "date")
    ("Genre" . "genre")
    ("Track" . "track"))
  "Fields shown in `music-meta-mode', as (LABEL . FFMPEG-KEY)."
  :type '(alist :key-type string :value-type string))

(defface music-meta-label '((t :inherit font-lock-keyword-face))
  "Face for field labels.")

(defface music-meta-file '((t :inherit font-lock-comment-face))
  "Face for the file line.")

(defvar-local music-meta--file nil)
(defvar-local music-meta--tags nil)

(defun music-meta--probe (file)
  "Return (KEY . VALUE) tags of FILE via ffprobe."
  (with-temp-buffer
    (unless (zerop (call-process "ffprobe" nil t nil
                                 "-v" "error" "-print_format" "json"
                                 "-show_format" file))
      (error "ffprobe failed on %s" file))
    (goto-char (point-min))
    (let* ((json (json-parse-buffer))
           (format (and json (gethash "format" json)))
           (tags (and format (gethash "tags" format))))
      (mapcar (lambda (field)
                (cons (cdr field) (or (and tags (gethash (cdr field) tags)) "")))
              music-meta-fields))))

(defun music-meta--write (file tags)
  "Write TAGS to FILE with ffmpeg, replacing the original file."
  (let ((tmp (make-temp-file
              (expand-file-name ".music-meta-" (file-name-directory file))
              nil ".mp3"))
        (args (list "-v" "error" "-y" "-i" file "-c" "copy" "-map" "0"
                    "-id3v2_version" "3" "-write_id3v1" "0")))
    (unwind-protect
        (progn
          (dolist (tag tags)
            (setq args (append args (list "-metadata"
                                          (concat (car tag) "=" (cdr tag))))))
          (unless (zerop (apply #'call-process "ffmpeg" nil nil nil
                                (append args (list tmp))))
            (error "ffmpeg failed to write %s" file))
          (set-file-modes tmp (file-modes file))
          (rename-file tmp file t))
      (when (file-exists-p tmp)
        (delete-file tmp)))))

(defun music-meta--collect ()
  "Parse buffer into (KEY . VALUE) tags."
  (let (result)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward "^\\([^:\n]+\\):[ \t]*\\(.*\\)$" nil t)
        (let ((field (assoc (match-string 1) music-meta-fields)))
          (when field
            (push (cons (cdr field) (string-trim (match-string 2))) result)))))
    (nreverse result)))

(defun music-meta--render ()
  "Insert the file path and metadata fields into the buffer."
  (let* ((line (line-number-at-pos))
         (col (current-column))
         (width (1+ (apply #'max (mapcar (lambda (f) (length (car f)))
                                        music-meta-fields))))
         (inhibit-read-only t))
    (erase-buffer)
    (insert (propertize (format "File: %s" music-meta--file)
                        'face 'music-meta-file 'read-only t
                        'rear-nonsticky t)
            (propertize "\n\n" 'read-only t 'rear-nonsticky t))
    (dolist (field music-meta-fields)
      (insert (propertize (format (format "%%-%ds  " width) (concat (car field) ":"))
                          'face 'music-meta-label 'read-only t
                          'rear-nonsticky t))
      (insert (or (cdr (assoc (cdr field) music-meta--tags)) ""))
      (insert (propertize "\n" 'read-only t 'rear-nonsticky t)))
    (goto-char (point-min))
    (forward-line (1- line))
    (move-to-column col)
    (set-buffer-modified-p nil)))

(defun music-meta--check-tools ()
  "Error if ffmpeg or ffprobe is missing."
  (unless (executable-find "ffmpeg")
    (user-error "ffmpeg not found"))
  (unless (executable-find "ffprobe")
    (user-error "ffprobe not found")))

(defun music-meta-revert (&rest _)
  "Reload tags from disk and redraw the buffer."
  (interactive)
  (setq music-meta--tags (music-meta--probe music-meta--file))
  (music-meta--render))

(defun music-meta-save ()
  "Write changed fields to the mp3 and redraw the buffer."
  (interactive)
  (let ((changed nil))
    (dolist (tag (music-meta--collect))
      (unless (equal (cdr tag) (cdr (assoc (car tag) music-meta--tags)))
        (push tag changed)))
    (if (null changed)
        (message "No changes")
      (music-meta--write music-meta--file (nreverse changed))
      (music-meta-revert)
      (message "Saved %s" (file-name-nondirectory music-meta--file)))))

;;;###autoload
(defun music-meta-open (file)
  "Open FILE's metadata in a `music-meta-mode' buffer."
  (interactive "fMp3 file: ")
  (music-meta--check-tools)
  (let* ((file (file-truename file))
         (buffer (get-buffer-create (format "*music-meta: %s*" file))))
    (with-current-buffer buffer
      (music-meta-mode)
      (setq music-meta--file file)
      (music-meta-revert))
    (pop-to-buffer buffer)))

(defun music-meta-quit ()
  "Kill this buffer and its window."
  (interactive)
  (quit-window t))

(defvar-keymap music-meta-mode-map
  "C-c C-c" #'music-meta-save
  "C-c C-k" #'music-meta-revert
  "C-c C-q" #'music-meta-quit)

(define-derived-mode music-meta-mode text-mode "Music-Meta"
  "Major mode for editing mp3 metadata with ffmpeg."
  (setq-local revert-buffer-function #'music-meta-revert)
  (setq-local buffer-undo-list t))

(provide 'music-meta-mode)

;;; music-meta-mode.el ends here
