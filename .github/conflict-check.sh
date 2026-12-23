export PYENV_ROOT=/pyenv
dnf install -yq openssl-devel || exit 1
echo "== before"
rpm -q openssl-devel openssl3-devel tk8-devel
echo "== install-prerequisites"
/pyenv/bin/pyenv install-prerequisites
echo "== exit $?"
rpm -q openssl-devel openssl3-devel tk8-devel
exit 0
