-- ESP-IDF cross-compiler pour clangd
local esp_idf_drivers = vim.fn.glob(
    vim.fn.expand(
        "~/.espressif/tools/xtensa-esp-elf/*/xtensa-esp-elf/bin/xtensa-esp32-elf-g++"
    ),
    false,
    true
)

vim.lsp.config("clangd", {
    cmd = vim.list_extend(
        { "clangd" },
        vim.tbl_map(function(driver)
            return "--query-driver=" .. driver
        end, esp_idf_drivers)
    ),
})

local servers = {
    clangd = "clangd",
    pyright = "pyright",
    nil_ls = "nil",
    bashls = "bash-language-server",
    texlab = "texlab",
    html = "vscode-html-language-server",
    cssls = "vscode-css-language-server",
    ts_ls = "typescript-language-server",
}

for server, executable in pairs(servers) do
    if vim.fn.executable(executable) == 1 then
        vim.lsp.enable(server)
    end
end


vim.diagnostic.config({
  virtual_lines = true,
  virtual_text = false,
})
