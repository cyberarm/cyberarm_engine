module CyberarmEngine
  class Renderer
    class ModelManager
      include OpenGLHelper

      class ModelData
        attr_accessor :positions_vbo_id, :normals_vbo_id, :uvs_vbo_id, :materials_vbo_id, :vao_id, :memory_usage

        def initialize
          @positions_vbo_id = -1
          @normals_vbo_id = -1
          @uvs_vbo_id = -1
          @materials_vbo_id = -1

          @vao_id = -1

          @memory_usage = 0
        end
      end

      def initialize
        @models = []
        @model_data = {}
      end

      def memory_usage
        @model_data.values.map(&:memory_usage).sum
      end

      def setup
      end

      def cleanup
      end

      def models
        @models.clone.freeze
      end

      def add_model(model)
        return model if @model_data[model.object_id]

        @models << model
        @model_data[model.object_id] = ModelData.new

        model
      end

      def setup_model(model)
        model_data = @model_data[model.object_id]
        model_data.positions_vbo_id = create_buffer if model_data.positions_vbo_id.negative?
        gl_error!
        model_data.normals_vbo_id = create_buffer if model_data.normals_vbo_id.negative?
        gl_error!
        model_data.uvs_vbo_id = create_buffer if model_data.uvs_vbo_id.negative?
        gl_error!
        model_data.materials_vbo_id = create_buffer if model_data.materials_vbo_id.negative?
        gl_error!

        model_data.vao_id = create_vertex_array if model_data.vao_id.negative?
        gl_error!

        while (hash = model.pending_meshes.shift)
          model.commit_mesh(hash)
        end

        model_data.memory_usage = 0

        GL.BindVertexArray(model_data.vao_id)
        gl_error!

        # positions
        data = model.meshes.map { |m| m.vertices }.flatten
        data_size = data.size * Fiddle::SIZEOF_FLOAT
        blob = pack_buffer_data_vector3f(data)
        model_data.memory_usage += data_size

        GL.BindBuffer(GL::ARRAY_BUFFER, model_data.positions_vbo_id)
        gl_error!
        GL.BufferData(GL::ARRAY_BUFFER, data_size, blob, GL::STATIC_DRAW)
        gl_error!
        GL.VertexAttribPointer(0, 3, GL::FLOAT, GL::FALSE, 0, nil)
        gl_error!
        GL.EnableVertexAttribArray(0)
        gl_error!

        # normals
        data = model.meshes.map { |m| m.normals }.flatten
        data_size = data.size * Fiddle::SIZEOF_FLOAT
        blob = pack_buffer_data_vector3f(data)
        model_data.memory_usage += data_size

        GL.BindBuffer(GL::ARRAY_BUFFER, model_data.normals_vbo_id)
        gl_error!
        GL.BufferData(GL::ARRAY_BUFFER, data_size, blob, GL::STATIC_DRAW)
        gl_error!
        GL.VertexAttribPointer(1, 3, GL::FLOAT, GL::FALSE, 0, nil)
        gl_error!
        GL.EnableVertexAttribArray(1)
        gl_error!

        # uvs

        # material ids

        GL.BindVertexArray(0)
        gl_error!
         GL.BindBuffer(GL::ARRAY_BUFFER, 0)
        gl_error!

        pp @model_data
      end

      def bind_model(model, &block)
        data = @model_data[model.object_id]
        GL.BindVertexArray(data.vao_id)
        gl_error!

        block&.call(model, data)
        gl_error!

        unbind_model(model) if block_given?
      end

      def unbind_model(model)
        GL.BindVertexArray(0)
        gl_error!
      end

      def remove_model(model)
        @models.delete(model)
      end
    end
  end
end
