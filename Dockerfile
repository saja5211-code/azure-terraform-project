# Cloud Website Deployment - static site served by Nginx
FROM nginx:alpine

# Copy the website into Nginx's default web root
COPY index.html style.css /usr/share/nginx/html/

# Nginx listens on port 80 inside the container
EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
