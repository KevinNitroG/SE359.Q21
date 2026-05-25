---@module 'lazy'
---@type LazySpec
return {
	{
		"joshzcold/cmp-jenkinsfile",
		cond = vim.env.JENKINS_URL ~= nil,
		ft = "jenkins",
		specs = {
			{
				"Saghen/blink.cmp",
				---@module 'blink.cmp'
				---@type fun(_, opts: blink.cmp.Config?): blink.cmp.Config
				opts = function(_, opts)
					return vim.tbl_deep_extend("force", opts or {}, {
						sources = {
							providers = {
								jenkinsfile = {
									name = "jenkinsfile",
									module = "blink.compat.source",
									opts = {
										jenkins_url = vim.env.JENKINS_URL,
										http = {
											basic_auth_user = vim.env.JENKINS_USER_ID,
											basic_auth_password = vim.env.JENKINS_PASSWORD,
										},
									},
								},
							},
							per_filetype = {
								jenkins = {
									"jenkinsfile",
								},
							},
						},
					})
				end,
			},
		},
		dependencies = {
			"Saghen/blink.cmp",
			"Saghen/blink.compat",
		},
	},
	{
		"ckipp01/nvim-jenkinsfile-linter",
		ft = "jenkins",
		config = function()
			local jenkinsfile_linter = require("jenkinsfile_linter")
			local should_enabled = jenkinsfile_linter.check_creds()

			if not should_enabled then
				vim.notify("Jenkinsfile linter is disabled because credentials are not set", vim.log.levels.WARN)
				return
			end
			local jenkins_group = vim.api.nvim_create_augroup("JenkinsLinter", { clear = true })

			vim.api.nvim_create_autocmd("FileType", {
				group = jenkins_group,
				pattern = "jenkins.groovy",
				callback = function(args)
					vim.api.nvim_create_autocmd("BufWritePost", {
						buffer = args.buf,
						callback = function()
							vim.schedule(jenkinsfile_linter.validate)
						end,
					})
				end,
			})
		end,
		dependencies = "nvim-lua/plenary.nvim",
	},
}
