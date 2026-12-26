#pragma once

#include <algorithm>
#include <array>
#include <cctype>
#include <string>
#include <string_view>

#include "../../util/i18n.h"

/** The article before a name put into an English text: "a %shipdesign%" may
  * become "a Outpost Ship". Other languages are left alone ("a" is a word of
  * its own in French and Spanish). */
namespace Articles {
    /** Whether the word that \a rest begins with takes "an". */
    inline bool TakesAn(std::string_view rest) {
        std::string word;
        for (const char c : rest.substr(0, 6))
            word += static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
        if (word.empty() || std::string_view{"aeiou"}.find(word.front()) == std::string_view::npos)
            return false;
        // Said with a "y" or "w" first: a unit, a European, a once-mighty.
        static constexpr std::array<std::string_view, 13> NOT_VOWELS{
            "unic", "unif", "unio", "uniq", "unis", "unit", "univ", "use", "usu", "ura", "eu", "one", "once"};
        return std::none_of(NOT_VOWELS.begin(), NOT_VOWELS.end(),
                            [&word](std::string_view start) { return word.starts_with(start); });
    }

    /** \a text with "a" before a vowel as "an", past markup and quotes. */
    inline std::string Corrected(const std::string& text, bool english) {
        if (!english)
            return text;
        std::string retval;
        retval.reserve(text.size() + 8);
        for (std::size_t i = 0; i < text.size(); ++i) {
            retval += text[i];
            if ((text[i] != 'a' && text[i] != 'A') || i + 1 >= text.size() || text[i + 1] != ' ')
                continue;
            // A word of its own; a capital one only where a sentence begins
            // (not "Class A engines").
            const auto before = i > 0 ? text[i - 1] : '\n';
            const auto sentence = text.find_last_not_of(' ', i > 0 ? i - 1 : 0);
            const bool starts = i == 0 || sentence == std::string::npos ||
                std::string_view{".:!?\n>"}.find(text[sentence]) != std::string_view::npos;
            if (std::string_view{" \n(\"'>["}.find(before) == std::string_view::npos ||
                (text[i] == 'A' && !starts))
                continue;
            auto next = i + 2;
            while (next < text.size()) {
                if (text[next] == '<') {
                    const auto close = text.find('>', next);
                    if (close == std::string::npos)
                        break;
                    next = close + 1;
                } else if (text[next] == '"' || text[next] == '\'') {
                    ++next;
                } else {
                    break;
                }
            }
            if (next < text.size() && TakesAn(std::string_view{text}.substr(next)))
                retval += 'n';
        }
        return retval;
    }

    inline std::string Corrected(const std::string& text)
    { return Corrected(text, Language() == "English"); }
}
