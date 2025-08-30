local cjson = require "cjson.safe"
local rnd = require "resty.random"
local str = require "resty.string"

ngx.header["Cache-Control"] = "no-store"
ngx.header["Content-Type"] = "text/html; charset=utf-8"

local args = ngx.req.get_uri_args()
local ret = args.ret or "/"

local DIFFICULTY = 21
local CHALLENGE_TTL = 120

local ua_md5 = ngx.md5(ngx.var.http_user_agent or "")
local nonce  = str.to_hex(rnd.bytes(16, true))

local dict = ngx.shared.pow_store
dict:set("chal:" .. nonce, cjson.encode({
    ts = ngx.time(), ua = ua_md5, diff = DIFFICULTY
}), CHALLENGE_TTL)

ngx.print(cjson.encode({ nonce = nonce, diff = DIFFICULTY }))
