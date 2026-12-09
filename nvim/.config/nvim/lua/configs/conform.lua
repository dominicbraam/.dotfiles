local options = {
	formatters_by_ft = {
		bash = { "shfmt" },
		c = { "clang-format" },
		css = { "prettier" },
		html = { "prettier" },
		javascript = { "prettier" },
		javascriptreact = { "prettier" },
		json = { "prettier" },
		lua = { "stylua" },
		markdown = { "prettier" },
		php = { "pretty-php" },
		python = { "black", "docformatter" },
		qml = { "qmlformat" },
		r = { "prettier" },
		rust = { "rustfmt" },
		sh = { "shfmt" },
		sql = { "sql-formatter" },
		toml = { "pyproject-fmt" },
		typescript = { "prettier" },
		typescriptreact = { "prettier" },
		yaml = { "prettier" },
		zsh = { "shfmt" },
	},
	formatters = {
		black = {
			prepend_args = { "--line-length", "79" },
		},
		clang_format = {
			prepend_args = {
				"--style={BasedOnStyle: LLVM, IndentWidth: 4, TabWidth: 4, UseTab: Never, ColumnLimit: 79}",
			},
		},
		docformatter = {
			command = "docformatter",
			args = {
				"--wrap-summaries",
				"79",
				"--wrap-descriptions",
				"79",
				"-",
			},
			stdin = true,
		},
		prettier = {
			prepend_args = {
				"--config-precedence",
				"prefer-file",
				"--tab-width",
				"4",
				"--print-width",
				"79",
			},
		},
		stylua = {
			prepend_args = {
				"--indent-type",
				"Tabs",
				"--indent-width",
				"4",
				"--column-width",
				"79",
			},
		},
		qmlformat = {
			command = "qmlformat",
		},
	},

	format_on_save = {
		-- These options will be passed to conform.format()
		timeout_ms = 2500,
		lsp_fallback = false,
	},
}

require("conform").setup(options)
