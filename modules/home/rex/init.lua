rex.bind("cmd+shift+r", "session.rename")

rex.set("resume.trust.nvim", {
  command = { "nvim", "-S", rex.match.under("/") },
})
