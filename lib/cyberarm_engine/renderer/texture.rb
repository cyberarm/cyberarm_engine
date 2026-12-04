module CyberarmEngine
  class Renderer
    # TODO: support loading DDS textures without first converting to RGBA
    #       see: https://gist.github.com/tilkinsc/13191c0c1e5d6b25fbe79bbd2288a673
    class Texture
      def initialize
      end

      def bound?
        @bound
      end

      def bind
        GL.glTexBind(@tex_id)
      end
    end
  end
end
