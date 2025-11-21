# Utilisation d'une image légère Nginx
FROM nginx:alpine

# Suppression de la configuration Nginx par défaut pour éviter les conflits
RUN rm /etc/nginx/conf.d/default.conf

# Copie de notre configuration personnalisée
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copie du code source (la page HTML/JS)
COPY index.html /usr/share/nginx/html/index.html

# Documentation du port exposé (le conteneur écoute sur le port 80)
EXPOSE 80

# Commande de lancement (par défaut dans l'image nginx, mais explicite c'est mieux)
CMD ["nginx", "-g", "daemon off;"]