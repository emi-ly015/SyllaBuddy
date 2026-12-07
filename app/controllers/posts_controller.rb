class PostsController < ApplicationController
  before_action :authenticate_user!

  def new
    @post = current_user.posts.build
  end

  def create
    @post = current_user.posts.build(post_params)

    if @post.save
      redirect_to new_post_path, notice: "Post published successfully"
    else
      flash.now[:alert] = post_error_message
      render :new, status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:content, :visibility)
  end

  def post_error_message
    return "Post cannot be empty" if @post.content.blank?

    @post.errors.full_messages.to_sentence
  end
end
