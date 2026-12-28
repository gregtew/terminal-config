-- Loads the Starship prompt into Command Prompt, through Clink.
-- Starship reads ~/.config/starship.toml, which PowerShell and Bash use too.
load(io.popen('starship init cmd'):read('*a'))()
