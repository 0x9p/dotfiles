-- Go templates: Neovim ships no settings for them, so the comment toggle would not know how
-- to comment a template action.
vim.bo.commentstring = "{{/* %s */}}"
