-- undercover: put back what on.lua changed.
local U = rawget(_G, "__undercover")
if U then
	for _, bind in ipairs(U.binds or {}) do
		pcall(function() bind:remove() end)
	end
	for _, rule in ipairs(U.rules or {}) do
		pcall(function() rule:set_enabled(false) end)
	end
	for _, rule in ipairs(U.layer_rules or {}) do
		pcall(function() rule:set_enabled(false) end)
	end
	for key, value in pairs(U.snapshot or {}) do
		pcall(U.set, key, value)
	end
	-- the animations the macOS profile changed
	for _, a in ipairs(U.anims_orig or {}) do
		local spec = { leaf = a.leaf, enabled = a.enabled, speed = a.speed }
		if a.curve:sub(1, 7) == "spring:" then
			spec.spring = a.curve:sub(8)
		else
			spec.bezier = a.curve ~= "" and a.curve or "default"
		end
		if a.style ~= "" then
			spec.style = a.style
		end
		if not pcall(hl.animation, spec) then
			spec.style = nil
			pcall(hl.animation, spec)
		end
	end
	-- the workspace rule for all workspaces: back to the user's values
	if U.wsrule then
		local orig = U.wsrule_orig
		if orig then
			local function gap(v, fallback)
				if v ~= nil then return v end
				if type(fallback) == "table" then return fallback.top or 0 end
				return fallback or 0
			end
			local snap = U.snapshot or {}
			pcall(hl.workspace_rule, {
				workspace = "",
				gaps_out = gap(orig.gaps_out, snap["general.gaps_out"]),
				gaps_in = gap(orig.gaps_in, snap["general.gaps_in"]),
			})
			pcall(function() U.wsrule:set_enabled(orig.enabled ~= false) end)
		else
			pcall(function() U.wsrule:set_enabled(false) end)
		end
	end
	_G.__undercover = nil
end
