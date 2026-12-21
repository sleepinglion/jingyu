Rails.application.routes.draw do
  root 'home#index'
  get 'home/popup'=>'home#popup'
  get 'home/no_aside'=>'home#no_aside'
  get 'feed',:to=>'home#feed'

  resources :intro, :blogs, :galleries, :notices, :faqs, :histories, :questions, :guest_books

  resources :faq_categories, only: [:index, :show]

  get 'tags/:tag', to: 'tags#index', as: :tag
  resources :comments, only: [:create, :destroy]

  # 로그인, 가입, 비밀번호 재설정
  scope '/users', module: 'users' do
    get    'login',  to: 'sessions#new',     as: :new_user_session
    post   'login',  to: 'sessions#create',  as: :user_session
    delete 'logout', to: 'sessions#destroy', as: :destroy_user_session

    get    'new',  to: 'registrations#new',    as: :new_user_registration
    get    'edit', to: 'registrations#edit',   as: :edit_user_registration
    post   '/',    to: 'registrations#create', as: :user_registration
    match  '/',    to: 'registrations#update', via: [:patch, :put]
    delete '/',    to: 'registrations#destroy'

    get    'password/new',  to: 'passwords#new',    as: :new_user_password
    get    'password/edit', to: 'passwords#edit',   as: :edit_user_password
    post   'password',      to: 'passwords#create', as: :user_password
    match  'password',      to: 'passwords#update', via: [:patch, :put]

    get    'auth/failure', to: 'omniauth_callbacks#failure'
    match  'auth/:provider',          to: 'omniauth_callbacks#passthru', via: [:get, :post], as: :user_omniauth_authorize
    match  'auth/:provider/callback', to: 'omniauth_callbacks#create',   via: [:get, :post], as: :user_omniauth_callback
  end
  get    '/login',  to: 'users/sessions#new',     as: :login_redirect
  delete '/logout', to: 'users/sessions#destroy', as: :logout_redirect

  # 관리자 로그인. 관리자도 users 테이블의 회원이다 (admin = true)
  get    'admins/login',  to: 'admins/sessions#new',     as: :new_admin_session
  post   'admins/login',  to: 'admins/sessions#create',  as: :admin_session
  delete 'admins/logout', to: 'admins/sessions#destroy', as: :destroy_admin_session

  namespace :admin do
    root to: 'home#index'

    resources :users
    resources :intro,:gallery_categories, :galleries, :faq_categories,:faqs, :blog_categories, :notices, :site, :intro, :contacts, :notices, :histories, :portfolios
    resources :questions do
      resources :question_comments
    end

    resources :blogs do
      resources :blog_comments
    end

    resources :questions do
      get 'password',:on=>:collection
      post 'password',:on=>:collection
      resources :question_comments
    end

    resources :guest_books do
      resources :guest_book_comments do
        get 'password',:on=>:collection
        post 'password',:on=>:collection
      end
    end

    # 목록에서 보임/숨김 토글 (Stimulus enable-toggle)
    %i[blogs galleries questions guest_books notices blog_categories gallery_categories].each do |name|
      resources name, only: [] do
        patch :enable, on: :member
      end
    end
  end
end
