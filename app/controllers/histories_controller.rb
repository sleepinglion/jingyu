class HistoriesController < ApplicationController
  before_action :authenticate_user!, :except => [:index,:show]
  before_action -> { authorize! :manage, History }, except: [:index, :show]
  before_action :set_history, only: [:edit, :update, :destroy]

  # 연혁은 소개 페이지에서 보여주므로 목록/상세 주소는 소개로 이동
  def index
    redirect_to intro_index_path, status: :moved_permanently
  end

  def show
    redirect_to intro_index_path, status: :moved_permanently
  end

  # GET /histories/new
  # GET /histories/new.json
  def new
    @history = History.new

    respond_to do |format|
      format.html # new.html.erb
      format.json { render json: @history }
    end
  end

  # GET /histories/1/edit
  def edit
  end

  # POST /histories
  # POST /histories.json
  def create
    @history = History.new(history_params)
    @history.user_id = current_user.id

    respond_to do |format|
      if @history.save
        format.html { redirect_to intro_index_path, :notice=> @controller_name +t(:message_success_create)}
        format.json { render json: @history, status: :created, location: @history }
      else
        format.html { render action: "new", status: :unprocessable_content }
        format.json { render json: @history.errors, status: :unprocessable_content }
      end
    end
  end

  # PUT /histories/1
  # PUT /histories/1.json
  def update
    respond_to do |format|
      if @history.update(history_params)
        format.html { redirect_to intro_index_path, :notice=> @controller_name +t(:message_success_update)}
        format.json { head :no_content }
      else
        format.html { render action: "edit", status: :unprocessable_content }
        format.json { render json: @history.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /histories/1
  # DELETE /histories/1.json
  def destroy
    @history.destroy

    respond_to do |format|
      format.html { redirect_to intro_index_path }
      format.json { head :no_content }
    end
  end

  private
  # Use callbacks to share common setup or constraints between actions.
  def set_history
    @history = History.find(params[:id])
  end

  # Never trust parameters from the scary internet, only allow the white list through.
  def history_params
    params.require(:history).permit(:year, :title, :content)
  end
end
