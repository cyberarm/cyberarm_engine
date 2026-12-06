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

        @pending = false
      end

      def changed!
        @pending = true
      end

      def pending?
        @pending
      end
    end
  end
end
