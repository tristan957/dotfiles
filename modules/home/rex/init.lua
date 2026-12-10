rex.bind("cmd+shift+r", "session.rename")

rex.set("resume.trust.neovim", {
  command = { "nvim", "-S", rex.match.under("/") },
})
