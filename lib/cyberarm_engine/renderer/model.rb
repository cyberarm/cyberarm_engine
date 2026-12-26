module CyberarmEngine
  class Renderer
    # "Container" for models with multiple meshes
    class Model
      attr_accessor :name
      attr_reader :pending_meshes

      def initialize
        @name = ""
        @meshes = []

        # [{ added: false, mesh: mesh }, { added: true, mesh: mesh }]
        @pending_meshes = []

        # Register model with ModelManager
        CyberarmEngine::Renderer.model_manager.add_model(self)
      end

      def pending?
        !@pending_meshes.empty?
      end

      # Returns frozen list of meshes
      # meshes are managed memory, prevent adding them to the array directly
      def meshes
        @meshes.clone.freeze
      end

      def add_mesh(mesh)
        @pending_meshes << { added: true, mesh: mesh }
      end

      def update_mesh(old_mesh, new_mesh)
        remove_mesh(old_mesh)
        add_mesh(new_mesh)
      end

      def commit_mesh(hash)
        @pending_meshes.delete(hash)

        if hash[:added]
          @meshes << hash[:mesh]
        else
          @meshes.delete(hash[:mesh])
        end
      end

      def remove_mesh(mesh)
        @pending_meshes << { added: false, mesh: mesh }
      end
    end
  end
end
