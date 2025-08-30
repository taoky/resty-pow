local dict = ngx.shared.pow_store

local ua = ngx.var.http_user_agent or ""
if not ua:find("^Mozilla") then
    -- pass
    return ngx.exit(ngx.HTTP_NO_CONTENT)
end

local token = ngx.var.cookie_pow_token
if token and dict:get("token:" .. token) then
    -- pass
    return ngx.exit(ngx.HTTP_NO_CONTENT)
end

-- fail, need PoW
return ngx.exit(ngx.HTTP_UNAUTHORIZED)
