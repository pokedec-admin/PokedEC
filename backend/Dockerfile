FROM node:18-alpine

WORKDIR /app

COPY package*.json ./

# Install essential tools
RUN apk add --no-cache postgresql-client

RUN npm install

COPY . .

EXPOSE 3000

CMD ["npm", "run", "dev"]
