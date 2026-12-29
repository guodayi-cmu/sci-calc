#ifndef EXPRESSION_BLOCK_H
#define EXPRESSION_BLOCK_H

#include "../Utils/Util.h"
#include "../UIElements/Text.h"
#include "../UIElements/Menu.h"
#include "../UIElements/Cursor.h"
#include "../UIElements/Box.h"
#include "../UIElements/InputBox.h"
#include "Expression.h"

class ExpressionBlock : public UIElement {
    public:
        // Keeps both the parsed expression (for the answer) and the original input string (for history).
        ExpressionBlock(int x, int y, int width, int height, Expression expression, std::string inputText);

        std::string copyAns();
        std::string getInput();

        void activate();

        void draw();

        void update();

    private:
        Text inputText;
        Text ans;
        Expression expression;
        std::string rawRes;
        std::string input;
};

#endif
