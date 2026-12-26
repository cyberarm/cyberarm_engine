module CyberarmEngine
  class Renderer
    # Various helpers to smooth over OpenGL's C-ness
    module OpenGLHelper
      def gl_error!
        e = GL.GetError
        if e != GL::NO_ERROR
          warn "OpenGL error detected by handler at: #{caller[0]}"
          warn "    #{GLU.ErrorString(e)} (#{e})\n"
        end
      end

      ### === Buffer Creation === ###

      private def create_generic_buffer(function, count)
        buffer = " " * 4 * count
        GL.send(function, count, buffer)

        buffer.unpack("L*")
      end

      private def delete_generic_buffers(function, list)
        GL.send(function, count, list.pack("L*"))
      end

      def create_buffers(count)
        create_generic_buffer(:GenBuffers, count)
      end

      def create_buffer
        create_buffers(1).first
      end

      def delete_buffers(list)
        delete_generic_buffers(:DeleteBuffers, list)
      end

      def delete_buffer(id)
        delete_buffers([id])
      end

      def create_framebuffers(count)
        create_generic_buffer(:GenFramebuffers, count)
      end

      def create_framebuffer
        create_framebuffers(1).first
      end

      def delete_framebuffers(list)
        delete_generic_buffers(:DeleteFramebuffers, list)
      end

      def delete_framebuffer(id)
        delete_framebuffers([id])
      end

      def create_vertex_arrays(count)
        create_generic_buffer(:GenVertexArrays, count)
      end

      def create_vertex_array
        create_vertex_arrays(1).first
      end

      def delete_vertex_arrays(list)
        delete_generic_buffers(:DeleteVertexArrays, list)
      end

      def delete_vertex_array(id)
        delete_vertex_arrays([id])
      end

      def create_textures(count)
        create_generic_buffer(:GenTextures, count)
      end

      def create_texture
        create_textures(1).first
      end

      def delete_textures(list)
        delete_generic_buffers(:DeleteTextures, list)
      end

      def delete_texture(id)
        delete_textures([id])
      end

      ### === Buffer Data Packer === ###

      def pack_buffer_data_floats(list)
        list.pack("f*")
      end

      def pack_buffer_data_vectornf(element_size, list)
        first_element = list.first

        raise "element_size must be greater than 0" unless element_size.positive?
        raise "Number of elements does not cleanly divide by #{element_size}" if (list.size % element_size).nonzero?

        prepped_list = case first_element
        when CyberarmEngine::Vector
          case element_size
          when 1
            list.map { |v| v.x }.flatten
          when 2
            list.map { |v| v.xy }.flatten
          when 3
            list.map { |v| v.xyz }.flatten
          when 4
            list.map { |v| v.to_a }.flatten
          else
            raise "CyberarmEngine::Vector only has 4 elements, not #{element_size}"
          end
        when Array
          raise "Unexpected array size. Expected #{element_size}, got #{first_element.size}" if first_element.size != element_size

          list.flatten
        when Float
          list
        else
          raise "Unknown element type: #{first_element.class}"
        end

        prepped_list.pack("f*")
      end

      def pack_buffer_data_vector2f(list)
        pack_buffer_data_vectornf(2, list)
      end

      def pack_buffer_data_vector3f(list)
        pack_buffer_data_vectornf(3, list)
      end

      def pack_buffer_data_vector4f(list)
        pack_buffer_data_vectornf(4, list)
      end
    end
  end
end
