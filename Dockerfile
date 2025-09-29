FROM node:20-alpine

RUN npm install -g omnicode

EXPOSE 3456

CMD ["omnicode",  "start"]
