-- Remove this module once convert-git-url.nvim ships the one missing from 102989d.
local function convert(url)
	local host, path = url:match("^git@([%w._-]+):(%S+)$")
	if host then
		return "https://" .. host .. "/" .. path
	end

	host, path = url:match("^https://([%w._-]+)/(%S+)$")
	if host then
		return "git@" .. host .. ":" .. path
	end
end

return { convert = convert }
