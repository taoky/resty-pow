FROM openresty/openresty:1.27.1.2-3-alpine-fat

RUN opm get openresty/lua-resty-string
WORKDIR /app

COPY nginx.conf /app/nginx.conf
COPY lua /app/lua
COPY html /app/html

RUN mkdir -p /app/logs /app/client_body_temp

RUN openresty -p /app -c nginx.conf -t
EXPOSE 8080

CMD ["openresty", "-g", "daemon off;", "-p", "/app", "-c", "nginx.conf"]
