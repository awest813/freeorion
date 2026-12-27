#ifndef _KeepAlive_h_
#define _KeepAlive_h_

#include <boost/asio/detail/socket_option.hpp>
#include <boost/asio/detail/socket_types.hpp>
#include <boost/asio/ip/tcp.hpp>

namespace Networking {
    /** Has the system check a quiet \a socket's connection, and close one that
      * went dead without a word (a lost WiFi, a sleeping computer) within
      * about a minute. Left to its defaults it takes hours.
      *
      * \a limit_unsent also closes one that doesn't take what is sent to it
      * for a minute. Not for a peer that may be too busy to read that long. */
    inline void SetKeepAlive(boost::asio::ip::tcp::socket& socket, [[maybe_unused]] bool limit_unsent) {
        namespace opt = boost::asio::detail::socket_option;
        boost::system::error_code ignored; // not vital: the connection works without
        socket.set_option(boost::asio::socket_base::keep_alive(true), ignored);
#if defined(TCP_KEEPIDLE)
        socket.set_option(opt::integer<IPPROTO_TCP, TCP_KEEPIDLE>(20), ignored);
#elif defined(TCP_KEEPALIVE)
        socket.set_option(opt::integer<IPPROTO_TCP, TCP_KEEPALIVE>(20), ignored);
#endif
#if defined(TCP_KEEPINTVL)
        socket.set_option(opt::integer<IPPROTO_TCP, TCP_KEEPINTVL>(5), ignored);
#endif
#if defined(TCP_KEEPCNT)
        socket.set_option(opt::integer<IPPROTO_TCP, TCP_KEEPCNT>(5), ignored);
#endif
#if defined(__linux__) && defined(TCP_USER_TIMEOUT)
        if (limit_unsent)
            socket.set_option(opt::integer<IPPROTO_TCP, TCP_USER_TIMEOUT>(60'000), ignored);
#endif
    }
}

#endif
