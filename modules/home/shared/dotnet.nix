{pkgs, ...}: {
  home.packages = with pkgs; [
    dotnet-sdk_10
  ];

  home.sessionVariables = {
    DOTNET_CLI_TELEMETRY_OPTOUT = "1";
    DOTNET_NOLOGO = "1";
    DOTNET_SKIP_FIRST_TIME_EXPERIENCE = "1";
  };

  programs.nixvim = {
    lsp.servers.csharp_ls.enable = true;

    plugins.treesitter.grammarPackages = with pkgs.vimPlugins.nvim-treesitter.builtGrammars; [
      c_sharp
      xml
    ];

    extraConfigLua = ''
      vim.filetype.add({ extension = { xaml = "xaml" } })
      vim.treesitter.language.register("xml", "xaml")
    '';
  };
}
