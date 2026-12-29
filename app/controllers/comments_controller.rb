class CommentsController < ApplicationController
  COMMENTABLE_TYPES = %w[Blog Question GuestBook].freeze

  before_action :authenticate_user!, only: [:create, :destroy]

  def create
    # 댓글을 달 수 있는 글만 허용하고, 숨김글·비밀글은 볼 수 있는 사람만 작성 가능
    raise ActiveRecord::RecordNotFound unless COMMENTABLE_TYPES.include?(commentable_type)

    commentable = commentable_type.constantize.find(commentable_id)
    ensure_visible!(commentable)
    authorize! :show, commentable
    @comment = Comment.build_from(commentable, current_user.id, body)

    respond_to do |format|
      if @comment.save
        make_child_comment
        format.html  { redirect_to(request.referrer, :notice => t('ui.comment_created')) }
      else
        format.html  { redirect_to(request.referrer, :alert => t('ui.comment_blank')) }
      end
    end
  end

  def destroy
    @comment = Comment.find_by(id: params[:id])

    # 본인 댓글 또는 관리자만 삭제 가능
    unless @comment && (@comment.user_id == current_user.id || current_user.admin?)
      return redirect_back(fallback_location: root_path, alert: t('ui.comment_delete_denied'))
    end

    @comment.delete
    respond_to do |format|
      format.html { redirect_back(fallback_location: root_path, notice: t('ui.comment_deleted')) }
      format.js
    end
  end

  private

  def comment_params
    params.require(:comment).permit(:body, :commentable_id, :commentable_type, :comment_id, :user_id)
  end

  def commentable_type
    comment_params[:commentable_type]
  end

  def commentable_id
    comment_params[:commentable_id]
  end

  def comment_id
    comment_params[:comment_id]
  end

  def body
    comment_params[:body]
  end

  def make_child_comment
    return "" if comment_id.blank?

    parent_comment = Comment.find comment_id
    @comment.move_to_child_of(parent_comment)
  end
end