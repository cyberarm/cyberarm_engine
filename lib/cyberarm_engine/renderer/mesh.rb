module CyberarmEngine
  class Renderer
    class Mesh
      attr_accessor :name
      attr_reader :triangles, :vertices, :uvs, :normals, :materials

      def initialize
        @name = ""
        @triangles = []
        @vertices = []
        @uvs = []
        @normals = []
        @materials = []

        @dirty = false
      end

      def changed!
        @dirty = true
      end

      def dirty?
        @dirty
      end
    end
  end
end
