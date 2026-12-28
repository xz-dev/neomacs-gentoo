#!/bin/bash
# Run inside a test root with a Neomacs pair selected and ebuild-mode installed.
set -euo pipefail

target=$(readlink /usr/bin/emacs)
[[ $target == emacs-*-neomacs ]]
slot=${target#emacs-}
slot=${slot%-neomacs}
[[ /usr/bin/emacs -ef /usr/bin/neomacs-${slot} ]]
[[ /usr/bin/emacsclient -ef /usr/bin/neomacsclient-${slot} ]]
unset EMACSLOADPATH NEOMACS_RUNTIME_ROOT XDG_CONFIG_HOME
HOME=$(mktemp -d /var/tmp/neomacs-startup.XXXXXXXX)
export HOME TERM=xterm
trap 'rm -rf -- "$HOME"' EXIT
cd "$HOME"
mkdir .emacs.d

# Batch mode skips init.el. A real terminal catches late -l site-gentoo loads.
cat > .emacs.d/init.el <<'EOF'
(when (featurep 'site-gentoo)
  (with-temp-buffer
    (ebuild-mode)
    (when (eq major-mode 'ebuild-mode)
      (write-region "ok" nil "~/autoload-ok"))))
EOF
timeout 20s script -qec 'emacs -nw --eval "(kill-emacs)"' /dev/null </dev/null >/dev/null
test -s autoload-ok

cat > .emacs.d/init.el <<'EOF'
(when (and (not (featurep 'site-gentoo)) (require 'ebuild-mode))
  (write-region "ok" nil "~/require-ok"))
EOF
timeout 20s script -qec 'emacs -nw --no-site-file --eval "(kill-emacs)"' /dev/null </dev/null >/dev/null
test -s require-ok

# Simulate a child of an editor running in a different slot.
mkdir lisp etc
actual=$(NEOMACS_RUNTIME_ROOT=$HOME emacs -Q --batch --eval '(princ data-directory)')
[[ $actual == "/usr/share/neomacs/${slot}/etc/" ]]

for flag in -Q --quick --no-site-lisp; do
	emacs "$flag" --batch --eval '
	  (when (or (featurep (quote site-gentoo))
	            (member "/usr/share/emacs/site-lisp" load-path)
	            (locate-library "ebuild-mode"))
	    (error "Unexpected Gentoo site-lisp"))'
done
