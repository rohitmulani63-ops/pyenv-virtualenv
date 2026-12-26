# Run the check in a container as a user that has to use sudo.
set -e
dnf install -yq sudo
useradd -u "$(stat -c %u /pyenv)" tester
echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
exec sudo -u tester -H bash /pyenv/.github/prereq-check.sh "$1"
