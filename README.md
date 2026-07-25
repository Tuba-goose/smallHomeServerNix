# A simple secure nixos server

    This server is running a declaritive docker stack to publish a blog, host files and serve music. I used caddy as a reverse dns to point incoming domains from the tunnel as requested. 
Then, to manage the blog/portfolio landing page I am using Ghost. 
Ghost is running as a container pointing to http://localhost:80 and then when caddy passes http://harmonichell.com ghost serves the webpage with http, once it reaches Cloudflair they use a cert for my domain to encrypt the traffic and serve it to the user over https. 
The same routing trick is used for both Nextcloud (the file hosting solution), and Navidrome (the music serving service). 
In the dockerStack.nix file nextcloud mnts another path, besides its own storage path, this is a duplicate of the Navidrome path. The path for Navidrome is rad only, because navidrome should not need to edit this. 
The path is then mounted as an external storage within nextcloud. This allows files to be uploaded to nextcloud and then automaticly have access to them in navidrome.

An example of the Caddy file located at /data/caddy/Caddyfile/Caddyfile 

'''
{
        auto_https off
}

http://music.harmonichell.com:80 {
        reverse_proxy localhost:4533
}

http://cloud.harmonichell.com:80 {
        reverse_proxy localhost:8080
}

http://harmonichell.com:80 {
        reverse_proxy localhost:2368
}
'''

Cloudflaired configured in dashboard to point each domain at http://localhost:80 through a tunnel.

    The private keys and information are handled by sops. 
Sops is  a nix module that encrypts data and allows it to be read as an ENV variable when the system is rebuilt. 
To set this up the first time on a system you will need sops, and age. 

On nix this can be done in a nix-shell with 'nix-shell -p sops age'

Then, inside of the directory with the rest of the repo, run 
'sudo mkdir -p /var/lib/sops-nix'
'sudo age-keygen -o /var/lib/sops-nix/key.txt'

This will create the private key, and store it in key.txt, then prints the public key to the terminal. Copy this value and note it, we will need it. 
Create the sops file with 'touch .sops.yaml'

add in the following infomation but replace the $server value with the key you noted down. 

```yaml
keys:
  - &server age1qyqszqgpqyqszqgpqyqszqgpqyqszqgpqyqszqgpqyqszqgpqyqszqgpqy...
creation_rules:
  - path_regex: secrets\.yaml$
    key_groups:
      - age:
          - *server
```
Now run 'sops secrets.yaml'

this will open an editor, fill in this file with the nextcloud admin password and the cloudflare tunnel token. Save and exit and the file will encrypt itslef. To edit this file just run 'sops secrets.yaml' again with the private key avaiable and the secrets file will decrypt and allow you to edit the values, like rotating a password.

