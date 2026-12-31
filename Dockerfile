FROM ruby:4.0.0
RUN apt-get update -qq && apt-get install -y build-essential libpq-dev nodejs npm
ENV ROOT="/amazon-chime-sdk-rails"
# Run the example application in production mode, which hides detailed error pages and development endpoints
ENV RAILS_ENV="production" RAILS_SERVE_STATIC_FILES="true" RAILS_LOG_TO_STDOUT="true"
WORKDIR ${ROOT}
COPY Gemfile ${ROOT}
COPY amazon-chime-sdk-rails.gemspec ${ROOT}
COPY lib/ ${ROOT}/lib/
RUN bundle install
COPY spec/rails_app/ ${ROOT}/spec/rails_app/
WORKDIR ${ROOT}/spec/rails_app
RUN SECRET_KEY_BASE_DUMMY=1 bin/rake db:migrate
RUN SECRET_KEY_BASE_DUMMY=1 bin/rake db:seed
RUN SECRET_KEY_BASE_DUMMY=1 bin/rails g chime_sdk:js
RUN SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
EXPOSE 3000
# Set SECRET_KEY_BASE in the deployment, or a random one is generated on each start
CMD ["sh", "-c", "export SECRET_KEY_BASE=${SECRET_KEY_BASE:-$(SECRET_KEY_BASE_DUMMY=1 bin/rails secret)} && bin/rails server -b 0.0.0.0"]
