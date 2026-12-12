rex.bind("cmd+shift+r", "session.rename")
rex.bind("cmd+shift+9", "session.previous")
rex.bind("cmd+shift+0", "session.next")

rex.set("resume.trust.neovim", {
  command = { "nvim", "-S", rex.match.under("/") },
})
