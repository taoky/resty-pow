local uri = ngx.var.uri

if uri and uri:find("^/_pow/") then
    return
end

local ua = ngx.var.http_user_agent or ""
if not ua:find("^Mozilla") then
    return
end

local token = ngx.var.cookie_pow_token
if token and #token > 0 then
    local dict = ngx.shared.pow_store
    if dict:get("token:" .. token) then
        return
    end
end

return ngx.redirect("/_pow/challenge?ret=" .. ngx.escape_uri(ngx.var.request_uri), 302)
