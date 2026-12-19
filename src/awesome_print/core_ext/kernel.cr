module AwesomePrint
  module KernelExtension
    macro ap!(*args, file = __FILE__, line = __LINE__, io = ::AwesomePrint.output, **options)
      {% unless args.empty? %}
        %arg_values = {
          {% for arg in args %}
            {{ arg }},
          {% end %}
        }

        %arg_expressions = {
          {% for arg in args %}
            {{ arg.stringify }},
          {% end %}
        }

        %ap_output = {{ io }}
        %ap_inspector = ::AwesomePrint::Inspector.from_defaults(
          io: %ap_output,
          {{ options.double_splat }}
        )

        {% for arg, i in args %}
          ::AwesomePrint.print(
            expression: %arg_expressions[{{ i }}],
            value: %arg_values[{{ i }}],
            file: {{ file }},
            line: {{ line }},
            io: %ap_output,
            inspector: %ap_inspector
          )
        {% end %}

        {% if args.size == 1 %}
          %arg_values.first
        {% else %}
          %arg_values
        {% end %}
      {% end %}
    end
  end
end

include AwesomePrint::KernelExtension
