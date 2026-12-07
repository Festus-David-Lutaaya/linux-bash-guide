# 21 · Working on remote machines: SSH

**You will learn:** how to log in to servers and clusters with SSH, set up key-based login, save
connection settings, copy files, open tunnels to remote web tools such as Jupyter, and work safely on
shared machines.

Remote commands need a server to connect to, so most examples here show typical output rather than
running live. `user@server.example.org` stands for your own account and server.

## Logging in

```bash
ssh user@server.example.org
```

The first time, SSH shows the server's **fingerprint** and asks whether to trust it. Check it against
the fingerprint your administrator published, then type `yes`. SSH remembers it in
`~/.ssh/known_hosts` and warns loudly if it ever changes (which can mean the server was rebuilt, or that
someone is intercepting the connection).

| option | does |
|---|---|
| `-p 2222` | a non-standard port |
| `-i ~/.ssh/key` | a specific private key |
| `-J jump.example.org` | connect through a gateway ("jump") host |
| `-L 8888:localhost:8888` | forward a port (see tunnels below) |
| `-X` / `-Y` | show graphical windows from the server (slow over long distances) |
| `-v` | verbose: debug connection problems |

Leave with `exit` or Ctrl + D. Run a single command without an interactive session:

```bash
ssh user@server.example.org 'df -h ~; nproc'
```

## SSH keys

Typing a password every time is slow and less secure. A **key pair** is better:

- the **private key** stays on your computer and must never be shared
- the **public key** is copied to every server you use

### Create a key

```bash
ssh-keygen -t ed25519 -C "learner laptop" -f ~/.ssh/id_ed25519 -N "" -q
ls -l ~/.ssh
```
```text
/home/learner/.ssh/id_ed25519 already exists.
Overwrite (y/n)? total 12
-rw------- 1 learner learner 573 Dec  7 20:46 config
-rw------- 1 learner learner 411 Dec  7 20:34 id_ed25519
-rw-r--r-- 1 learner learner  96 Dec  7 20:34 id_ed25519.pub
```

On your own computer, set a **passphrase** when asked (here `-N ""` skips it only so the example runs
unattended). The passphrase protects the key if your laptop is stolen; `ssh-agent` remembers it so you
type it once per session.

```bash
cat ~/.ssh/id_ed25519.pub
```
```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFSfoAMQdwcSV6sXJhDpu7ICeU6XC/3RFCsLHKO9j44j learner laptop
```

The `.pub` file is the public key: safe to share. The other file is private, and SSH refuses to use it
unless only you can read it (permissions `600`, lesson 05).

### Copy the public key to a server

```bash
ssh-copy-id user@server.example.org
```

This appends your public key to `~/.ssh/authorized_keys` on the server. Next time, `ssh` logs in
without a password. Where `ssh-copy-id` is unavailable, paste the `.pub` contents into the server's
`~/.ssh/authorized_keys` (permissions `600`, folder `~/.ssh` `700`). Services such as GitHub have a web
page for public keys.

## Saving settings: ~/.ssh/config

Instead of remembering user names, ports and keys, describe each machine once:

```bash
cat > ~/.ssh/config << 'EOF'
Host lab
    HostName server.example.org
    User learner
    IdentityFile ~/.ssh/id_ed25519

Host hpc
    HostName login.cluster.example.org
    User learner
    ProxyJump gateway.example.org
    ServerAliveInterval 60

Host *
    AddKeysToAgent yes
EOF
chmod 600 ~/.ssh/config
ssh -G lab 2>/dev/null | grep -E "^(hostname|user|port|identityfile) "
```
```text
user learner
hostname server.example.org
port 22
identityfile ~/.ssh/id_ed25519
```

`ssh -G` prints the settings SSH would use, without connecting. Now `ssh lab` is enough, and every tool
built on SSH understands the short name:

```bash
ssh lab
scp results.csv lab:~/project/
rsync -avz data/ hpc:/scratch/learner/data/
```

`ServerAliveInterval 60` sends a small message every minute, which stops idle connections being
dropped by firewalls.

## Copying files

The tools from lesson 12, with remote paths written `host:path`:

```bash
scp lab:~/project/figure.png .                       # one file from the server
scp -r analysis/ lab:~/project/                      # a folder to the server
rsync -avzP lab:~/project/results/ results/          # sync a folder, resumable
sftp lab                                             # interactive: ls, cd, get, put, exit
```

Graphical tools that use the same SSH connection include FileZilla, WinSCP (Windows), Cyberduck (macOS)
and VS Code's *Remote - SSH* extension, which edits files on the server as if they were local.

## Tunnels: using remote web tools

Many tools (Jupyter, RStudio Server, dashboards) serve a web page on the server. A tunnel forwards a
port on your laptop to the server, so you can open it in your own browser:

```bash
# on the server, inside tmux so it survives disconnection:
jupyter lab --no-browser --port 8888

# on your laptop, in a second terminal:
ssh -N -L 8888:localhost:8888 lab
```

Then open `http://localhost:8888` on your laptop. `-N` means "no command, just the tunnel". On a cluster,
Jupyter should run on a compute node (lesson 26); forward to it with `-L 8888:nodename:8888` through the
login node.

## Working well on remote machines

1. **use tmux** for anything that runs more than a few minutes (lesson 19)
2. **check where you are** before destructive commands: the host name in your prompt (lesson 20)
3. **mind shared resources**: check `nproc`, `free -h` and `top` before starting heavy work, and use
   `nice`
4. **keep data on the server**: analyse it where it lives instead of copying it back and forth
5. **never store passwords in scripts**; use keys, and protect private keys with `chmod 600`
6. **edit remote files with VS Code Remote - SSH** or a terminal editor, not by copying them back and
   forth

## Troubleshooting

| message | likely cause |
|---|---|
| `Permission denied (publickey)` | key not on the server, wrong user name, or wrong key file permissions |
| `Connection timed out` | wrong host name, firewall, or VPN needed |
| `Connection refused` | wrong port, or SSH not running on the server |
| `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!` | the server changed, or interception; confirm with the administrator before `ssh-keygen -R host` |
| `Broken pipe` after idle time | add `ServerAliveInterval 60` |

`ssh -v lab` prints every step of the connection, which usually shows where it fails.

## Summary

| task | command |
|---|---|
| log in, run one command | `ssh user@host`, `ssh host 'cmd'` |
| create a key | `ssh-keygen -t ed25519` |
| install the key | `ssh-copy-id user@host` |
| short names | `~/.ssh/config` with `Host`, `HostName`, `User` |
| copy files | `scp`, `rsync -avzP`, `sftp` |
| tunnel a web tool | `ssh -N -L 8888:localhost:8888 host` |
| debug | `ssh -v host` |

## Further reading

- [OpenSSH manual pages](https://www.openssh.com/manual.html)
- [ssh_config manual](https://man.openbsd.org/ssh_config)
- [GitHub: connecting with SSH](https://docs.github.com/en/authentication/connecting-to-github-with-ssh)

---

[← 20 environment and software](../04_systems_and_remote/20_environment_and_software.md) · [course home](../README.md) · [22 git for scripts →](../04_systems_and_remote/22_git_for_scripts.md)
