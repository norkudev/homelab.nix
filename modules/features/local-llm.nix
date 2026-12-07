{
  ...
}: {
  # Local LLM inference (llama-server with Vulkan backend)
  flake.modules.nixos.local-llm = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      # Local LLM (llama-server with Vulkan backend)
      llama-cpp-vulkan
      vulkan-tools
    ];
  };
}
