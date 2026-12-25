// talk.cpp
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

#include "engine/talk.h"

#include <array>
#include <stdexcept>
#include <utility>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#else
#include <csignal>
#include <sys/wait.h>
#include <unistd.h>
#endif

namespace xge
{
#ifdef _WIN32
	struct Talk::Ends
	{
		HANDLE process{};
		HANDLE toIt{};
		HANDLE fromIt{};

		explicit Ends(const std::string& command)
		{
			SECURITY_ATTRIBUTES passedOn{ sizeof(SECURITY_ATTRIBUTES), nullptr, TRUE };
			HANDLE itsIn{};
			HANDLE itsOut{};
			if (!CreatePipe(&itsIn, &toIt, &passedOn, 0) || !CreatePipe(&fromIt, &itsOut, &passedOn, 0)) { throw std::runtime_error("no pipe to '" + command + "'"); }
			SetHandleInformation(toIt, HANDLE_FLAG_INHERIT, 0);
			SetHandleInformation(fromIt, HANDLE_FLAG_INHERIT, 0);

			STARTUPINFOA start{};
			start.cb = sizeof(start);
			start.dwFlags = STARTF_USESTDHANDLES;
			start.hStdInput = itsIn;
			start.hStdOutput = itsOut;
			start.hStdError = GetStdHandle(STD_ERROR_HANDLE);
			PROCESS_INFORMATION started{};
			std::string line = command; // CreateProcess may write in it
			const BOOL runs = CreateProcessA(nullptr, line.data(), nullptr, nullptr, TRUE, 0, nullptr, nullptr, &start, &started);
			CloseHandle(itsIn);
			CloseHandle(itsOut);
			if (!runs)
			{
				CloseHandle(toIt);
				CloseHandle(fromIt);
				throw std::runtime_error("'" + command + "' does not start");
			}
			CloseHandle(started.hThread);
			process = started.hProcess;
		}

		~Ends()
		{
			CloseHandle(toIt);
			CloseHandle(fromIt);
			WaitForSingleObject(process, INFINITE);
			CloseHandle(process);
		}

		Ends(const Ends&) = delete;
		Ends& operator=(const Ends&) = delete;

		// How many bytes went, or came; 0 when it has ended.
		std::size_t send(const char* bytes, std::size_t count) const
		{
			DWORD sent{};
			return WriteFile(toIt, bytes, static_cast<DWORD>(count), &sent, nullptr) ? sent : 0;
		}

		std::size_t take(char* bytes, std::size_t count) const
		{
			DWORD taken{};
			return ReadFile(fromIt, bytes, static_cast<DWORD>(count), &taken, nullptr) ? taken : 0;
		}
	};
#else
	struct Talk::Ends
	{
		pid_t process{};
		int toIt{};
		int fromIt{};

		explicit Ends(const std::string& command)
		{
			std::array<int, 2> in{};
			std::array<int, 2> out{};
			if (pipe(in.data()) != 0 || pipe(out.data()) != 0) { throw std::runtime_error("no pipe to '" + command + "'"); }
			std::signal(SIGPIPE, SIG_IGN); // one that has ended is found by its silence
			process = fork();
			if (process < 0) { throw std::runtime_error("'" + command + "' does not start"); }
			if (process == 0)
			{
				dup2(in[0], STDIN_FILENO);
				dup2(out[1], STDOUT_FILENO);
				for (const int end : { in[0], in[1], out[0], out[1] }) { close(end); }
				execl("/bin/sh", "sh", "-c", ("exec " + command).c_str(), static_cast<char*>(nullptr));
				_exit(127);
			}
			close(in[0]);
			close(out[1]);
			toIt = in[1];
			fromIt = out[0];
		}

		~Ends()
		{
			close(toIt);
			close(fromIt);
			waitpid(process, nullptr, 0);
		}

		Ends(const Ends&) = delete;
		Ends& operator=(const Ends&) = delete;

		// How many bytes went, or came; 0 when it has ended.
		std::size_t send(const char* bytes, std::size_t count) const
		{
			const ssize_t sent = write(toIt, bytes, count);
			return sent > 0 ? static_cast<std::size_t>(sent) : 0;
		}

		std::size_t take(char* bytes, std::size_t count) const
		{
			const ssize_t taken = ::read(fromIt, bytes, count);
			return taken > 0 ? static_cast<std::size_t>(taken) : 0;
		}
	};
#endif

	Talk::Talk(const std::string& commandOfIt) : ends(std::make_unique<Ends>(commandOfIt)), command(commandOfIt) {}

	Talk::~Talk() = default;

	std::string Talk::ask(const std::string& line)
	{
		const std::string asked = line + "\n";
		for (std::size_t sent = 0; sent < asked.size();)
		{
			const std::size_t more = ends->send(asked.data() + sent, asked.size() - sent);
			if (more == 0) { throw std::runtime_error("'" + command + "' has ended"); }
			sent += more;
		}
		std::array<char, 4096> bytes{};
		while (true)
		{
			if (const std::size_t end = read.find('\n'); end != std::string::npos)
			{
				std::string answer = read.substr(0, end);
				read.erase(0, end + 1);
				if (!answer.empty() && answer.back() == '\r') { answer.pop_back(); }
				return answer;
			}
			const std::size_t more = ends->take(bytes.data(), bytes.size());
			if (more == 0) { throw std::runtime_error("'" + command + "' ended when asked: " + line); }
			read.append(bytes.data(), more);
		}
	}
}
