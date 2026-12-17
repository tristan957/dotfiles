if vim.g.loaded_review then
  return
end
vim.g.loaded_review = true

vim.api.nvim_create_user_command("Review", function(args)
  require("review").command(args)
end, {
  bang = true,
  range = true,
  desc = "Review the commit(s) under the cursor, or toggle the review with !",
})

vim.keymap.set("c", "<Plug>(review-insert-base)", function()
  return require("review").insert_base()
end, { expr = true, desc = "Insert the review base" })
