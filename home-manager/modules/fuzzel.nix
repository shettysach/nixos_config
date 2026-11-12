{
  programs.fuzzel = {
    enable = true;

    settings = {
      main = {
        width = 35;
        lines = 10;
        horizontal-pad = 10;
        vertical-pad = 10;
        inner-pad = 5;
        line-height = 20;
        image-size-ratio = 1;
        prompt = "❯ ";
      };

      border = {
        width = 1;
        radius = 0;
      };

      key-bindings = {
        prev = "none";
        next = "none";
        prev-with-wrap = "Up Control+p";
        next-with-wrap = "Down Control+n";
      };
    };
  };
}
