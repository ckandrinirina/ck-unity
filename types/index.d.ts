// The ck-unity mod holds no $.state: the guard is stateless and the update row reads a module
// variable. Declared so the plugin's `types` entry resolves like the other ck plugins'.

declare module "claude-code" {
  interface PluginState {
    "ck-unity": Record<string, never>;
  }
}
