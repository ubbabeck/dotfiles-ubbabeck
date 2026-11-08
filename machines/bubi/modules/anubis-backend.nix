# Where nginx serves the sites to Anubis. Loopback only: anything that could
# reach this listener directly would skip the bot checks.
{
  addr = "127.0.0.1";
  port = 8088;
}
