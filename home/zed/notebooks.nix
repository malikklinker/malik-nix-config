{ ... }:
{
  # Register the system Python environment (NumPy, Matplotlib, SciPy, pandas,
  # SymPy, ipykernel) as a Jupyter kernel for Zed's built-in REPL and JupyterLab.
  xdg.dataFile."jupyter/kernels/python3-system/kernel.json".text = builtins.toJSON {
    argv = [
      "/run/current-system/sw/bin/python3"
      "-m"
      "ipykernel_launcher"
      "-f"
      "{connection_file}"
    ];
    display_name = "Python 3 (System)";
    language = "python";
    metadata = {
      debugger = true;
    };
  };

  programs.zed-editor = {
    userSettings.jupyter = {
      enabled = true;
      kernel_selections.python = "python3-system";
    };
    userTasks = [
      {
        label = "Marimo: Edit current file";
        command = "/run/current-system/sw/bin/marimo";
        args = [
          "edit"
          "--watch"
          "$ZED_FILE"
        ];
        save = "current";
      }
      {
        label = "Marimo: New scratchpad";
        command = "/run/current-system/sw/bin/marimo";
        args = [ "new" ];
      }
      {
        label = "JupyterLab: Open in project";
        command = "/run/current-system/sw/bin/jupyter";
        args = [
          "lab"
          "$ZED_WORKTREE_ROOT"
        ];
      }
    ];
  };
}
