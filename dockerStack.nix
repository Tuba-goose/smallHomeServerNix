{ config, pkgs, ... }: {

	virtualisation.docker = {
		enable = true;
		autoPrune = {
			enable = true;
			dates = "weekly";
		};
	};

	users.users.evelynn.extraGroups = [ "docker" ];

	sops.defaultSopsFile = ./secrets.yaml;
	sops.age.keyFile = "/var/lib/sops-nix/key.txt";

	sops.secrets."nextcloud-env" = { };
	sops.secrets."cloudflared-env" = { };
	sops.secrets."ghost-env" = { };

	networking.firewall.allowedTCPPorts = [];

	systemd.tmpfiles.rules = [
		"d /data/nextcloud 0755 evelynn users -"
		"d /data/navidrome 0755 evelynn users -"
		"d /data/blog 0755 evelynn users -"
		"d /data/media/ 0755 evelynn users -"
		"d /data/caddy 0755 evelynn users -"
		"d /data/jellyfin/config 0755 evelynn users -"
    		"d /data/jellyfin/cache 0755 evelynn users -"
		"d /data/media/music 0777 evelynn users -"
		"d /data/media/tv 0777 evelynn users -"
		"d /data/media/movies 0777 evelynn users -"
	];

	virtualisation.oci-containers = {
		backend = "docker";

		containers = {
			nextcloud = {
				image = "nextcloud:latest";
				autoStart = true;

				ports = [ "8080:80" ];

				volumes = [
					"/data/nextcloud:/var/www/html"
					"/data/media/music:/mnt/music-library"
					"/data/media/movies:/mnt/movies"
					"/data/media/tv:/mnt/tv"
				];

				environment = {
					NEXTCLOUD_ADMIN_USER = "admin";

					NEXTCLOUD_TRUSTED_DOMAINS = "cloud.harmonichell.com";
				};
				
				environmentFiles = [ config.sops.secrets."nextcloud-env".path ];
			};
			
			navidrome = {
				image = "deluan/navidrome:latest";
				autoStart = true;
				
				ports = [ "4533:4533" ];

				volumes = [
					"/data/navidrome:/data"
					"/data/media/music:/music:ro"
				];

				environment = {
					ND_SCANSCHEDULE = "1h";
				};
			};

			blog = {
				image = "ghost:5-alpine";
				autoStart = true;

				ports = [ "2368:2368" ];

				volumes = [
					"/data/blog:/var/lib/ghost/content"
				];

				environment = {
					url = "https://harmonichell.com";
					database__client = "sqlite3";
					database__connection__filename = "content/data/ghost.db";

					mail__transport = "SMTP";
					mail__from = "\"harmonichell\" <noreply@mail.harmonichell.com>";

					mail__options__host = "smtp.mailgun.org";
					mail__options__port = "587";
					mail__options__secure = "false";
				};	

				environmentFiles = [ config.sops.secrets."ghost-env".path ];
				
			};

			caddy = {
				image = "caddy:latest";
				autoStart = true;

				ports = [ "80:80" ];

				extraOptions = [ "--network=host" ];

				volumes = [
					"/data/caddy/Caddyfile/Caddyfile:/etc/caddy/Caddyfile:ro"
				];
			};

			
			jellyfin = {
  				image = "jellyfin/jellyfin:latest";
  				autoStart = true;
  				ports = [ "8096:8096" ];
  				volumes = [
    					"/data/jellyfin/config:/config"
    					"/data/jellyfin/cache:/cache"
    					"/data/media/tv:/media/tv:ro"
    					"/data/media/movies:/media/movies:ro"
  				];
			};


		 	cloudflared = {
				image = "cloudflare/cloudflared:latest";
				autoStart = true;

				# tells cloudflared to run as a tunnel
				cmd = [ "tunnel" "--no-autoupdate" "run" ];

				#let the container access the other networks
				extraOptions = [ "--network=host" ];

				environmentFiles = [ config.sops.secrets."cloudflared-env".path ];
			};	
		};
	};
}
