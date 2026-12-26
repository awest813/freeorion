#pragma once

#include <algorithm>
#include <regex>
#include <string>
#include <vector>

#include <boost/algorithm/string/join.hpp>
#include <boost/algorithm/string/replace.hpp>
#include <boost/algorithm/string/split.hpp>
#include <boost/algorithm/string/trim.hpp>

#include "Articles.h"
#include "../ClientApp.h"
#include "../../Empire/Empire.h"
#include "../../universe/Conditions.h"
#include "../../universe/ValueRefs.h"
#include "../../util/i18n.h"

/** The game's descriptions of conditions ("that has Population of at most
  * 0.000000", "that belongs to source's owner empire") made readable. */
namespace ConditionText {
    /** \a text with every sentence made from the stringtable entry \a key
      * with \a said as its first value beginning with \a wanted instead.
      * What follows the second value is left as it is. */
    inline void ReplaceFirstValue(std::string& text, const char* key, const std::string& said,
                                  const std::string& wanted)
    {
        std::string start = UserString(key);
        const auto second = start.find("%2%");
        if (start.find("%1%") >= second || second == std::string::npos)
            return;
        start.erase(second);
        boost::replace_all(text, boost::replace_all_copy(start, "%1%", said),
                           boost::replace_all_copy(start, "%1%", wanted));
    }

    /** \a text with its numbers without trailing zeros. */
    inline std::string ShortNumbers(const std::string& text) {
        static const std::regex zeros{R"((\d)\.0+(?!\d)|(\.\d*[1-9])0+(?!\d))"};
        return std::regex_replace(text, zeros, "$1$2");
    }

    /** \a text with game rules by their titles rather than their names. */
    inline std::string WithRuleTitles(const std::string& text) {
        static const std::regex names{R"(\bRULE_[A-Z0-9_]+\b)"};
        std::string retval;
        auto last = text.cbegin();
        for (std::sregex_iterator it{text.begin(), text.end(), names}, end; it != end; ++it) {
            retval.append(last, (*it)[0].first);
            const auto name = it->str();
            retval += UserStringExists(name) ? "\"" + UserString(name) + "\"" : name;
            last = (*it)[0].second;
        }
        return retval.append(last, text.cend());
    }

    /** \a text with numbers without trailing zeros, nothing said twice, and
      * the player's empire where the game says "source's owner" (the empire
      * that wants to build) or leaves the empire out. */
    inline std::string Readable(std::string text) {
        text = WithRuleTitles(ShortNumbers(text));
        // The game's texts are put together with stray spaces.
        static const std::regex doubled{R"((\S) {2,})"};
        static const std::regex after_bracket{R"(([(\[]) +)"};
        static const std::regex before_bracket{R"((\S) +([)\]]))"};
        text = std::regex_replace(text, doubled, "$1 ");
        text = std::regex_replace(text, before_bracket, "$1$2");
        text = std::regex_replace(text, after_bracket, "$1");
        const auto source_owner =
            ValueRef::Variable<int>(ValueRef::ReferenceType::SOURCE_REFERENCE, "Owner").Description();
        const auto say = [](const char* key, const auto& value)
        { return boost::io::str(FlexibleFormat(UserString(key)) % value); };
        boost::replace_all(text, say("DESC_EMPIRE_AFFILIATION_SELF", source_owner), UserString("DESC_OWN_EMPIRE"));
        boost::replace_all(text, say("DESC_EMPIRE_AFFILIATION_SELF_NOT", source_owner),
                           UserString("DESC_OWN_EMPIRE_NOT"));
        const auto* app = ClientApp::GetApp();
        if (const auto empire = app ? app->GetContext().GetEmpire(app->EmpireID()) : nullptr) {
            for (const auto* key : {"DESC_ENQUEUED", "DESC_ENQUEUED_NOT", "DESC_ENQUEUED_BUILDING",
                                    "DESC_ENQUEUED_BUILDING_NOT", "DESC_ENQUEUED_BUILDING_SUBTYPE",
                                    "DESC_ENQUEUED_BUILDING_SUBTYPE_NOT", "DESC_ENQUEUED_DESIGN",
                                    "DESC_ENQUEUED_DESIGN_NOT"})
                ReplaceFirstValue(text, key, "", empire->Name());
            boost::replace_all(text, source_owner, empire->Name());
        }
        boost::replace_all(text, boost::io::str(FlexibleFormat(UserString("DESC_NUMBER")) % "0" % "0" % ""),
                           UserString("DESC_NO_OBJECTS"));

        std::vector<std::string> lines, said;
        boost::split(lines, text, [](char c) { return c == '\n'; });
        for (auto& line : lines)
            if (std::find(said.begin(), said.end(), line) == said.end())
                said.push_back(std::move(line));
        return Articles::Corrected(boost::join(said, "\n"));
    }

    /** What \a condition asks for, one line for each thing that must hold.
      * Empty when anything will do. */
    inline std::string Lines(const Condition::Condition& condition) {
        const auto* all = dynamic_cast<const Condition::And*>(&condition);
        if (!all) {
            auto text = condition.Description();
            if (text == UserString("DESC_ALL"))
                return {};
            if (text == UserString("DESC_NONE"))
                text = UserString("DESC_NEVER_BUILT");
            return "• " + boost::trim_copy(Readable(std::move(text)));
        }
        std::string retval;
        for (const auto* operand : all->OperandsRaw()) {
            const auto line = operand ? Lines(*operand) : std::string{};
            // Some conditions ask for the same thing twice.
            if (line.empty() || retval.find(line + "\n") != std::string::npos)
                continue;
            retval += line + "\n";
        }
        boost::trim_right(retval);
        return retval;
    }
}
