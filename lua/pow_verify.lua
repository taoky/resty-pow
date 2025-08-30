local cjson = require "cjson.safe"
local bit = require "bit"
local sha256 = require "resty.sha256"
local str = require "resty.string"
local rnd = require "resty.random"

ngx.req.read_body()
local body = ngx.req.get_body_data() or ""
local data, err = cjson.decode(body)
if not data then
    return ngx.exit(ngx.HTTP_BAD_REQUEST)
end

local nonce_hex = data.nonce
local counter = tonumber(data.counter)
if type(nonce_hex) ~= "string" or type(counter) ~= "number" then
    return ngx.exit(ngx.HTTP_BAD_REQUEST)
end
counter = math.floor(counter)
if counter < 0 or counter > 4294967295 then
    return ngx.exit(ngx.HTTP_BAD_REQUEST)
end

local dict = ngx.shared.pow_store
local rec_json = dict:get("chal:" .. nonce_hex)
if not rec_json then
    return ngx.exit(ngx.HTTP_FORBIDDEN)
end
local rec = cjson.decode(rec_json) or {}
local ua_md5 = ngx.md5(ngx.var.http_user_agent or "")
if ua_md5 ~= rec.ua then
    return ngx.exit(ngx.HTTP_FORBIDDEN)
end
if ngx.time() - (rec.ts or 0) > 180 then
    dict:delete("chal:" .. nonce_hex)
    return ngx.exit(ngx.HTTP_FORBIDDEN)
end
local DIFF = tonumber(rec.diff) or 21

local function hex_to_bytes(s)
    return (s:gsub("..", function(cc)
        return string.char(tonumber(cc, 16))
    end))
end

local function be32(n)
    return string.char(
        bit.band(bit.rshift(n,24), 0xff),
        bit.band(bit.rshift(n,16), 0xff),
        bit.band(bit.rshift(n, 8), 0xff),
        bit.band(n, 0xff)
    )
end

local nonce_bytes = hex_to_bytes(nonce_hex)

local sha = sha256:new()
sha:update(nonce_bytes)
sha:update(be32(counter))
local digest = sha:final()

local function has_leading_zero_bits(d, bits)
    local full = math.floor(bits / 8)
    local rem = bits % 8
    for i=1,full do
        if d:byte(i) ~= 0 then return false end
    end
    if rem > 0 then
        local b = d:byte(full+1)
        if bit.rshift(b, 8 - rem) ~= 0 then
            return false
        end
    end
    return true
end

if not has_leading_zero_bits(digest, DIFF) then
    return ngx.exit(ngx.HTTP_FORBIDDEN)
end

dict:delete("chal:" .. nonce_hex)

local token = (str.to_hex(rnd.bytes(16, true)))
dict:set("token:" .. token, cjson.encode({
    ua = ua_md5, at = ngx.time()
}), 300)

local cookie = "pow_token=" .. token .. "; Max-Age=300; Path=/; HttpOnly; SameSite=Lax"
if ngx.var.scheme == "https" then
    cookie = cookie .. "; Secure"
end
ngx.header["Set-Cookie"] = cookie

ngx.header["Content-Type"] = "application/json"
ngx.say(cjson.encode({ ok = true }))
