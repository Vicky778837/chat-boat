# class Api::V1::ChatsController < ApplicationController
#   # before_action :authenticate_user!

#   def show
#     chat = User.first.chats.first_or_create
#     render json: chat.messages
#   end

#   def create
#     user = User.first
#     chat = user.chats.first_or_create

#     # Save user message
#     user_message = chat.messages.create!(
#       role: "user",
#       content: params[:message]
#     )

#     # Single AI call
#     response = RubyLLM.chat(model: "gpt-5-nano")
#                       .ask(params[:message])

#     # Extract string safely
#     json_string =
#       if response.content.is_a?(String)
#         response.content
#       else
#         response.content.text
#       end

#     # Extract only JSON block (safe guard)
#    binding.pry
#     json_string = json_string.match(/\{.*\}/m)[0]

#     data = JSON.parse(json_string)

#     # Create user from extracted data
#     extracted_user = User.create(name: data["name"],email: data["email"])

#     # Save assistant message
#     assistant_message = chat.messages.create!(
#       role: "assistant",
#       content: json_string
#     )

#     render json: {
#       user_message: user_message.content,
#       assistant_message: assistant_message.content,
#       created_user: extracted_user
#     }
#   rescue JSON::ParserError
#     render json: { error: "Invalid JSON from AI" }, status: :unprocessable_entity
#   end
# end


class Api::V1::ChatsController < ApplicationController
  STEPS = %w[name email password].freeze

  def show
    chat = User.first.chats.first_or_create
    render json: chat.messages
  end

  def create
    chat = User.first.chats.first_or_create

    session[:reg_step] ||= "name"
    session[:reg_data] ||= {}

    step       = session[:reg_step]
    user_input = params[:message].to_s.strip

    chat.messages.create!(role: "user", content: user_input)

    session[:reg_data][step] = user_input

    current_index = STEPS.index(step)
    next_step     = STEPS[current_index + 1]

    if next_step
      session[:reg_step] = next_step
      prompt = build_prompt(step, user_input, next_step)
    else
      reg = session[:reg_data]
     binding.pry
      # Save to your existing users table
      User.create!(name: reg["name"],email:  reg["email"])

      session[:reg_step] = nil
      session[:reg_data] = nil

      prompt = "The user just finished registration. Their name is #{reg['name']} and email is #{reg['email']}. " \
               "Write a short, warm confirmation message that their account has been created successfully."
    end

    response   = RubyLLM.chat(model: "gpt-4o-mini").ask(prompt)
    reply_text = response.content.is_a?(String) ? response.content : response.content.text

    chat.messages.create!(role: "assistant", content: reply_text)

    render json: { assistant_message: reply_text }

  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def build_prompt(completed_step, value, next_step)
    if value == "__init__"
      "You are a registration assistant. Greet the user warmly and ask them to enter a name to get started."
    else
      next_label = next_step == "password" ? "a password" : "their #{next_step}"
      "The user is registering. They just provided their #{completed_step}: '#{value}'. " \
      "Acknowledge it briefly and ask them to provide #{next_label} to continue."
    end
  end
end