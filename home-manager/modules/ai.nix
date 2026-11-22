{
  pkgs,
  inputs,
  self,
  ...
}:
let
  aiTools = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  selfPkgs = self.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  programs.herdr = {
    enable = true;
    package = aiTools.herdr;
  };

  # herdr's official agent skill: spawn panes/worktrees/agents from inside a
  # herdr pane and wait for their results.
  home.file.".claude/skills/herdr/SKILL.md".source = "${aiTools.herdr.src}/SKILL.md";
  # git-surgeon ships a skill teaching agents how to use its git primitives.
  home.file.".claude/skills/git-surgeon".source =
    "${aiTools.git-surgeon}/share/git-surgeon/skills/git-surgeon";

  home.packages = [
    aiTools.openspec
    aiTools.ccstatusline
    selfPkgs.claude-code
    pkgs.pueue
    aiTools.tuicr
    aiTools.git-surgeon
    aiTools.jscpd
    aiTools.herdr-app
    aiTools.spec-kit
    pkgs.nushell
  ];
}
