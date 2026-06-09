FROM ruby:4.0.5-slim

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
  build-essential \
  git \
  curl \
  libpq-dev \
  default-libmysqlclient-dev \
  libyaml-dev \
  libxml2-dev \
  libxslt-dev \
  libcurl4-openssl-dev \
  libffi-dev \
  libicu-dev \
  libssl-dev \
  zlib1g-dev \
  shared-mime-info \
  && rm -rf /var/lib/apt/lists/*

# Install Node.js LTS for asset compilation
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - && \
  apt-get install -y --no-install-recommends nodejs && \
  rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy dependency files and required helpers first (for layer caching)
COPY Gemfile Gemfile.lock ./
COPY lib/gemfile_helper.rb lib/
COPY vendor/gems/ vendor/gems/
COPY package.json package-lock.json ./

# Install Ruby dependencies
RUN bundle config set --local without 'test development' && \
  bundle install --jobs 4

# Install Node dependencies
RUN npm ci --production

# Copy the rest of the application
COPY . .

# Precompile assets
RUN APP_SECRET_TOKEN=secret DATABASE_ADAPTER=postgresql ON_HEROKU=true \
  bundle exec rake assets:precompile

EXPOSE 3000

CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
